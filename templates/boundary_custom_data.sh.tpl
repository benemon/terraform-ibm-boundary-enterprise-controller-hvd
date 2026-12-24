#! /bin/bash
set -Eeuo pipefail
trap 'log "ERROR" "Command failed at line $LINENO (exit $?)"' ERR

LOGFILE="/var/log/boundary-cloud-init.log"
MAINTENANCE_LOGFILE="/var/log/boundary-maintenance.log"
SYSTEMD_DIR="/etc/systemd/system"
BOUNDARY_DIR_CONFIG="/etc/boundary.d"
BOUNDARY_CONFIG_PATH="$BOUNDARY_DIR_CONFIG/controller.hcl"
BOUNDARY_DIR_TLS="$BOUNDARY_DIR_CONFIG/tls"
BOUNDARY_DIR_LICENSE="/opt/boundary/license"
BOUNDARY_DIR_LOGS="/var/log/boundary"
# Output of database init and migrate. Boundary prints the database URL, with its password, when it cannot
# connect, so this directory is root's alone and is not sent to Cloud Logs.
BOUNDARY_DIR_DATABASE_LOGS="/var/log/boundary-database"
BOUNDARY_DIR_BIN="/usr/bin"
BOUNDARY_USER="boundary"
BOUNDARY_GROUP="boundary"
PRODUCT="boundary"
BOUNDARY_VERSION="${boundary_version}"
VERSION=$BOUNDARY_VERSION
REQUIRED_PACKAGES="unzip jq curl openssl"
ADDITIONAL_PACKAGES="${additional_package_names}"
IAM_TOKEN_REQUEST="/etc/boundary-iam-token-request"
SM_URL="https://${sm_instance_guid}.private.${sm_region}.secrets-manager.appdomain.cloud"
DB_QUERY="sslmode=verify-full&sslrootcert=$BOUNDARY_DIR_TLS/db-ca.pem"

function log {
  local level="$1"
  local message="$2"
  local timestamp=$(date +"%Y-%m-%d %H:%M:%S")
  local log_entry="$timestamp [$level] - $message"

  echo "$log_entry" | tee -a "$LOGFILE"
}

function exit_script {
  if [[ "$1" == 0 ]]; then
    log "INFO" "Boundary custom_data script finished successfully!"
  else
    log "ERROR" "Boundary custom_data script finished with error code $1."
  fi

  exit "$1"
}

function detect_architecture {
  local ARCHITECTURE=""
  local OS_ARCH_DETECTED=$(uname -m)

  case "$OS_ARCH_DETECTED" in
    "x86_64"*)
      ARCHITECTURE="linux_amd64"
      ;;
    *)
      # The IBM Cloud Logs agent is published for amd64 only.
      log "ERROR" "Unsupported architecture detected: '$OS_ARCH_DETECTED'. "
      exit_script 1
      ;;
  esac

  echo "$ARCHITECTURE"
}

function detect_os_distro {
  local OS_DISTRO_NAME=$(grep "^NAME=" /etc/os-release | cut -d"\"" -f2)
  local OS_DISTRO_DETECTED

  case "$OS_DISTRO_NAME" in
    "Ubuntu"*)
      OS_DISTRO_DETECTED="ubuntu"
      ;;
    "Red Hat"*)
      OS_DISTRO_DETECTED="rhel"
      ;;
    *)
      log "ERROR" "'$OS_DISTRO_NAME' is not a supported Linux OS distro for Boundary."
      exit_script 1
  esac

  echo "$OS_DISTRO_DETECTED"
}

# configure_sshd refuses password logins, whatever the image's own setting. The first value sshd reads wins,
# so the file sorts before the image's and cloud-init's drop-ins.
function configure_sshd() {
  cat > /etc/ssh/sshd_config.d/00-key-only.conf <<EOF
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin prohibit-password
EOF
  chmod 0600 /etc/ssh/sshd_config.d/00-key-only.conf
  sshd -t
  systemctl reload-or-restart ssh 2>/dev/null || systemctl reload-or-restart sshd
}

function install_packages() {
  local os_distro="$1"

  if [[ "$os_distro" == "ubuntu" ]]; then
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -y
    apt-get install -y $REQUIRED_PACKAGES gnupg postgresql-client $ADDITIONAL_PACKAGES
  elif [[ "$os_distro" == "rhel" ]]; then
    dnf install -y $REQUIRED_PACKAGES gnupg2 postgresql $ADDITIONAL_PACKAGES
  else
    log "ERROR" "Unable to determine package manager"
  fi
}

function get_iam_token {
  (
    umask 077
    cat > "$IAM_TOKEN_REQUEST" <<EOF
header = "Content-Type: application/x-www-form-urlencoded"
data-urlencode = "grant_type=urn:ibm:params:oauth:grant-type:apikey"
data-urlencode = "apikey=${node_api_key}"
EOF
  )
  curl -sS --fail -X POST "https://iam.cloud.ibm.com/identity/token" --config "$IAM_TOKEN_REQUEST" | jq -r .access_token
}

# install_logs_agent installs the IBM Cloud Logs agent and sends this script's log and the files Boundary
# writes its events to. Files only: the agent's journal input is not supported by IBM and stops the agent on
# RHEL 10. It runs before Boundary is installed and configured, so that a failed start is visible outside the node.
function install_logs_agent() {
  local os_distro="$1"
  local bucket="https://logs-router-agent-install-packages.s3.us.cloud-object-storage.appdomain.cloud"
  local package work_dir

  if [[ "$os_distro" == "ubuntu" ]]; then
    package="logs-router-agent-ubuntu$(. /etc/os-release && echo "$VERSION_ID" | cut -d. -f1)-${cloud_logs_agent_version}.deb"
  else
    # IBM publishes no package for RHEL 10; the RHEL 9 package is used.
    package="logs-router-agent-${cloud_logs_agent_version}.rpm"
  fi

  work_dir=$(mktemp -d)
  curl -sSL --fail --output-dir "$work_dir" -O "$bucket/$package" -O "$bucket/$package.sha256"
  (cd "$work_dir" && sha256sum -c "$package.sha256")
  if [[ "$os_distro" == "ubuntu" ]]; then
    apt-get install -y "$work_dir/$package"
  else
    # IBM does not sign the package, and dnf on RHEL 9 refuses an unsigned one. Its checksum was verified above.
    rpm -i "$work_dir/$package"
  fi
  rm -rf "$work_dir"

  # The agent's health endpoint listens on every address by default.
  sed -i 's/^\(  HTTP_Listen  *\).*/\1127.0.0.1/' /etc/fluent-bit/fluent-bit.conf

  cat > /etc/fluent-bit/inputs.conf <<EOF
[INPUT]
  Name              tail
  Tag               host.*
  Path              $LOGFILE,$MAINTENANCE_LOGFILE,$BOUNDARY_DIR_LOGS/*.log
  Path_Key          file
  DB                /var/lib/fluent-bit/fluent-bit.DB
  Buffer_Chunk_Size 32KB
  Buffer_Max_Size   256KB
  Skip_Long_Lines   On
  Refresh_Interval  10
  Read_from_Head    On
  storage.type      filesystem
  storage.pause_on_chunks_overlimit on
EOF

  # Boundary prints the database URL, with its password, in a connection error. No record that holds one
  # leaves the node.
  cat >> /etc/fluent-bit/filters.conf <<EOF

[FILTER]
  Name    grep
  Match   *
  Exclude log postgresql://
EOF

  cat > /etc/fluent-bit/outputs.conf <<EOF
[OUTPUT]
  Name                logger-icl-output-plugin
  Id                  icl-output-plugin
  Match               *
  Retry_Limit         False
  Target_Host         ${cloud_logs_ingress_host}
  Target_Port         3443
  Target_Path         /logs/v1/singles
  Authentication_Mode IAMAPIKey
  IAM_Environment     PrivateProduction
  Logging_Level       info
EOF

  # The agent takes its API key from the environment. It is the node's key, copied from the token request.
  (
    umask 077
    {
      echo "APPLICATION_NAME=${friendly_name_prefix}-boundary"
      echo "SUBSYSTEM_NAME=$(hostname -s)"
      sed -n 's/^data-urlencode = "apikey=\(.*\)"$/IAM_API_KEY=\1/p' "$IAM_TOKEN_REQUEST"
    } > /etc/fluent-bit/env.conf
  )

  systemctl daemon-reload
  systemctl enable fluent-bit
  systemctl restart fluent-bit
}

# The token request holds the node's API key; nothing needs it after the secrets are read.
function remove_iam_token_request {
  rm -f "$IAM_TOKEN_REQUEST"
}

function user_group_create {
  sudo groupadd --system $BOUNDARY_GROUP
  sudo useradd --system -m -d $BOUNDARY_DIR_CONFIG -g $BOUNDARY_GROUP $BOUNDARY_USER
}

function directory_create {
  directories=( $BOUNDARY_DIR_CONFIG $BOUNDARY_DIR_TLS $BOUNDARY_DIR_LICENSE $BOUNDARY_DIR_LOGS )

  for directory in "$${directories[@]}"; do
    mkdir -p $directory
    sudo chown $BOUNDARY_USER:$BOUNDARY_GROUP $directory
    sudo chmod 750 $directory
  done

  mkdir -p $BOUNDARY_DIR_DATABASE_LOGS
  chmod 700 $BOUNDARY_DIR_DATABASE_LOGS
}

function checksum_verify {
  local os_arch="$1"

  # https://www.hashicorp.com/en/trust/security
  log "INFO" "Verifying the integrity of the $${PRODUCT} binary."
  export GNUPGHOME=./.gnupg
  log "INFO" "Importing HashiCorp GPG key."
  sudo curl -s https://www.hashicorp.com/.well-known/pgp-key.txt | gpg --import

  log "INFO" "Downloading $${PRODUCT} binary"
  sudo curl -Os https://releases.hashicorp.com/"$${PRODUCT}"/"$${VERSION}"/"$${PRODUCT}"_"$${VERSION}"_"$${os_arch}".zip
  log "INFO" "Downloading Boundary Enterprise binary checksum files"
  sudo curl -Os https://releases.hashicorp.com/"$${PRODUCT}"/"$${VERSION}"/"$${PRODUCT}"_"$${VERSION}"_SHA256SUMS
  log "INFO" "Downloading Boundary Enterprise binary checksum signature file"
  sudo curl -Os https://releases.hashicorp.com/"$${PRODUCT}"/"$${VERSION}"/"$${PRODUCT}"_"$${VERSION}"_SHA256SUMS.sig
  log "INFO" "Verifying the signature file is untampered."
  gpg --verify "$${PRODUCT}"_"$${VERSION}"_SHA256SUMS.sig "$${PRODUCT}"_"$${VERSION}"_SHA256SUMS
  log "INFO" "Using sha256sum to verify the checksum of the $${PRODUCT} binary."
  sha256sum -c "$${PRODUCT}"_"$${VERSION}"_SHA256SUMS --ignore-missing
  log "INFO" "Checksum verification passed for the $${PRODUCT} binary."

  sudo rm -f "$${PRODUCT}"_"$${VERSION}"_SHA256SUMS "$${PRODUCT}"_"$${VERSION}"_SHA256SUMS.sig
}

function install_boundary_binary {
  local os_arch="$1"

  log "INFO" "Deploying Boundary Enterprise binary to $BOUNDARY_DIR_BIN unzip and set permissions"
  sudo unzip -o "$${PRODUCT}"_"$${BOUNDARY_VERSION}"_"$${os_arch}".zip boundary -d $BOUNDARY_DIR_BIN
  sudo unzip -o "$${PRODUCT}"_"$${BOUNDARY_VERSION}"_"$${os_arch}".zip -x boundary -d $BOUNDARY_DIR_LICENSE
  sudo rm -f "$${PRODUCT}"_"$${BOUNDARY_VERSION}"_"$${os_arch}".zip

  sudo chmod 0755 $BOUNDARY_DIR_BIN/boundary
  sudo chown $BOUNDARY_USER:$BOUNDARY_GROUP $BOUNDARY_DIR_BIN/boundary
  sudo ln -sf $BOUNDARY_DIR_BIN/boundary /usr/local/bin/boundary

  log "INFO" "Boundary binary installed successfully at $BOUNDARY_DIR_BIN/boundary"
}

# retrieve_secret_from_sm writes one field of a Secrets Manager secret to an owner-only file. The value never
# sits in a shell variable.
function retrieve_secret_from_sm {
  local SECRET_ID="$1"
  local FIELD="$2"
  local DESTINATION_PATH="$3"

  log "INFO" "Retrieving '$FIELD' of secret '$SECRET_ID' from Secrets Manager."
  (
    umask 077
    curl -sS --fail -H "Accept: application/json" --config - "$SM_URL/api/v2/secrets/$SECRET_ID" <<EOF | jq -j --arg field "$FIELD" '.[$field] // empty' > "$DESTINATION_PATH"
header = "Authorization: Bearer $IAM_TOKEN"
EOF
  )
  sudo chown $BOUNDARY_USER:$BOUNDARY_GROUP $DESTINATION_PATH
  sudo chmod 400 $DESTINATION_PATH
}

function retrieve_secrets {
  retrieve_secret_from_sm "${sm_secret_ids.license}" "payload" "$BOUNDARY_DIR_LICENSE/license.hclic"
  # A public certificate carries its chain in this field; an imported one is served as it was stored.
  retrieve_secret_from_sm "${sm_secret_ids.tls}" "certificate" "$BOUNDARY_DIR_TLS/cert.pem"
  retrieve_secret_from_sm "${sm_secret_ids.tls}" "private_key" "$BOUNDARY_DIR_TLS/key.pem"
  retrieve_secret_from_sm "${sm_secret_ids.database_admin_password}" "payload" "$BOUNDARY_DIR_CONFIG/database-admin-password"
  retrieve_secret_from_sm "${sm_secret_ids.database_user_password}" "payload" "$BOUNDARY_DIR_CONFIG/database-user-password"
  retrieve_secret_from_sm "${sm_secret_ids.kms_api_key}" "payload" "$BOUNDARY_DIR_CONFIG/kms-api-key"

  for PEM_PATH in "$BOUNDARY_DIR_TLS/cert.pem" "$BOUNDARY_DIR_TLS/key.pem"; do
    if ! grep -q "\-\-\-\-\-BEGIN " "$PEM_PATH"; then
      log "ERROR" "Certificate file '$PEM_PATH' does not appear to contain PEM-formatted data. Aborting."
      exit_script 7
    fi
  done

  echo "${db_ca_base64}" | base64 -d > "$BOUNDARY_DIR_TLS/db-ca.pem"
  chown $BOUNDARY_USER:$BOUNDARY_GROUP "$BOUNDARY_DIR_TLS/db-ca.pem"
  chmod 400 "$BOUNDARY_DIR_TLS/db-ca.pem"
}

# install_tls_refresh installs a daily timer that fetches the certificate again and reloads Boundary when it
# has changed, so a renewed certificate is served without replacing the controllers.
function install_tls_refresh {
  cat > /usr/local/sbin/boundary-tls-refresh <<'SCRIPT'
#!/bin/bash
set -euo pipefail
umask 077
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# The node's API key, which the log agent also uses.
. /etc/fluent-bit/env.conf
token=$(curl -sS --fail -X POST "https://iam.cloud.ibm.com/identity/token" --config - <<CURL | jq -r .access_token
header = "Content-Type: application/x-www-form-urlencoded"
data-urlencode = "grant_type=urn:ibm:params:oauth:grant-type:apikey"
data-urlencode = "apikey=$IAM_API_KEY"
CURL
)
curl -sS --fail -H "Accept: application/json" --config - "https://${sm_instance_guid}.private.${sm_region}.secrets-manager.appdomain.cloud/api/v2/secrets/${sm_secret_ids.tls}" > "$work/secret.json" <<CURL
header = "Authorization: Bearer $token"
CURL
jq -j '.certificate' "$work/secret.json" > "$work/cert.pem"
jq -j '.private_key' "$work/secret.json" > "$work/key.pem"

if cmp -s "$work/cert.pem" /etc/boundary.d/tls/cert.pem; then
  exit 0
fi
openssl x509 -in "$work/cert.pem" -noout -checkend 86400
# A certificate that does not belong to the key would be served to no one's benefit; it is not installed.
[[ "$(openssl x509 -in "$work/cert.pem" -noout -pubkey | openssl sha256)" == "$(openssl pkey -in "$work/key.pem" -pubout | openssl sha256)" ]]
install -m 0400 -o boundary -g boundary "$work/key.pem" /etc/boundary.d/tls/key.pem
install -m 0400 -o boundary -g boundary "$work/cert.pem" /etc/boundary.d/tls/cert.pem
systemctl reload boundary
echo "Boundary TLS certificate replaced."
SCRIPT
  chmod 0700 /usr/local/sbin/boundary-tls-refresh

  cat > "$SYSTEMD_DIR/boundary-tls-refresh.service" <<EOF
[Unit]
Description=Fetch the Boundary TLS certificate from Secrets Manager and reload Boundary when it has changed

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/boundary-tls-refresh
StandardOutput=append:$MAINTENANCE_LOGFILE
StandardError=append:$MAINTENANCE_LOGFILE
EOF
  cat > "$SYSTEMD_DIR/boundary-tls-refresh.timer" <<EOF
[Unit]
Description=Daily check for a renewed Boundary TLS certificate

[Timer]
OnCalendar=daily
RandomizedDelaySec=6h
Persistent=true

[Install]
WantedBy=timers.target
EOF
  systemctl daemon-reload
  systemctl enable --now boundary-tls-refresh.timer
}

function generate_boundary_config {
  local PRIVATE_IP="$(hostname -I | awk '{print $1}')"

  # The controller connects as a user that is not admin; init and migrate use admin.
  (
    umask 077
    printf 'postgresql://%s:%s@%s:%s/%s?%s' "${db_user}" "$(cat $BOUNDARY_DIR_CONFIG/database-user-password)" "${db_host}" "${db_port}" "${db_name}" "$DB_QUERY" > "$BOUNDARY_DIR_CONFIG/database-url"
    printf 'postgresql://admin:%s@%s:%s/%s?%s' "$(cat $BOUNDARY_DIR_CONFIG/database-admin-password)" "${db_host}" "${db_port}" "${db_name}" "$DB_QUERY" > "$BOUNDARY_DIR_CONFIG/database-migration-url"

    cat > "$BOUNDARY_CONFIG_PATH" <<EOF
disable_mlock = true

controller {
  name                = "$(hostname -s)"
  public_cluster_addr = "${cluster_addr}"
%{ if auth_token_time_to_live != "" ~}
  auth_token_time_to_live = "${auth_token_time_to_live}"
%{ endif ~}

  database {
    url           = "file://$BOUNDARY_DIR_CONFIG/database-url"
    migration_url = "file://$BOUNDARY_DIR_CONFIG/database-migration-url"
  }

  license = "file://$BOUNDARY_DIR_LICENSE/license.hclic"
}

listener "tcp" {
  address       = "0.0.0.0:9200"
  purpose       = "api"
  tls_cert_file = "$BOUNDARY_DIR_TLS/cert.pem"
  tls_key_file  = "$BOUNDARY_DIR_TLS/key.pem"

  proxy_protocol_behavior         = "allow_authorized"
  proxy_protocol_authorized_addrs = "${join(",", api_lb_cidrs)}"
}

listener "tcp" {
  address = "$PRIVATE_IP:9201"
  purpose = "cluster"
}

listener "tcp" {
  address       = "0.0.0.0:9203"
  purpose       = "ops"
  tls_cert_file = "$BOUNDARY_DIR_TLS/cert.pem"
  tls_key_file  = "$BOUNDARY_DIR_TLS/key.pem"
}

events {
  audit_enabled        = true
  observations_enabled = true
  sysevents_enabled    = true

  sink {
    name        = "events"
    event_types = ["system", "error", "observation"]
    format      = "cloudevents-json"

    file {
      path             = "$BOUNDARY_DIR_LOGS"
      file_name        = "events.log"
      rotate_bytes     = 104857600
      rotate_duration  = "24h"
      rotate_max_files = 7
    }
  }

  sink {
    name        = "audit"
    event_types = ["audit"]
    format      = "cloudevents-json"

    file {
      path             = "$BOUNDARY_DIR_LOGS"
      file_name        = "audit.log"
      rotate_bytes     = 104857600
      rotate_duration  = "24h"
      rotate_max_files = 32
    }
  }
}
%{ for purpose, key_id in kms_keys ~}

kms "ibmkp" {
  purpose     = "${purpose}"
  api_key     = "$(cat $BOUNDARY_DIR_CONFIG/kms-api-key)"
  instance_id = "${kms_instance_id}"
  key_id      = "${key_id}"
  endpoint    = "${kms_endpoint}"
}
%{ endfor ~}
EOF
  )

  chown $BOUNDARY_USER:$BOUNDARY_GROUP "$BOUNDARY_CONFIG_PATH" "$BOUNDARY_DIR_CONFIG/database-url" "$BOUNDARY_DIR_CONFIG/database-migration-url"
  chmod 400 "$BOUNDARY_CONFIG_PATH" "$BOUNDARY_DIR_CONFIG/database-url" "$BOUNDARY_DIR_CONFIG/database-migration-url"
}

function template_boundary_systemd {
  local kill_cmd=$(which kill)
  sudo bash -c "cat > $SYSTEMD_DIR/boundary.service" <<EOF
[Unit]
Description="HashiCorp Boundary - Identity-based access management for dynamic infrastructure"
Documentation=https://www.boundaryproject.io/docs
Requires=network-online.target
After=network-online.target
ConditionFileNotEmpty=$BOUNDARY_CONFIG_PATH

[Service]
User=$BOUNDARY_USER
Group=$BOUNDARY_GROUP
ProtectSystem=full
ProtectHome=read-only
PrivateTmp=yes
PrivateDevices=yes
ExecStart=$BOUNDARY_DIR_BIN/boundary server -config=$BOUNDARY_CONFIG_PATH
ExecReload=$${kill_cmd} --signal HUP \$MAINPID
KillMode=process
KillSignal=SIGINT
Restart=on-failure
RestartSec=5
TimeoutStopSec=30
LimitNOFILE=65536
LimitMEMLOCK=infinity

[Install]
WantedBy=multi-user.target
EOF
}

# grant_database_privileges lets the controller's user use what the admin user's migrations create. Every
# user the service creates runs as the role ibm-cloud-base-user. Init changes from the admin user to the
# controller's user as soon as the migrations are done, so the privileges must exist before the tables do.
function grant_database_privileges {
  local psql_exit=0
  # Every controller runs this at first boot; the lock makes them take turns.
  PGPASSWORD="$(cat $BOUNDARY_DIR_CONFIG/database-admin-password)" psql "host=${db_host} port=${db_port} dbname=${db_name} user=admin sslmode=verify-full sslrootcert=$BOUNDARY_DIR_TLS/db-ca.pem" -v ON_ERROR_STOP=1 > "$BOUNDARY_DIR_DATABASE_LOGS/privileges.log" 2>&1 <<EOF || psql_exit=$?
begin;
select pg_advisory_xact_lock(hashtext('boundary default privileges'));
grant usage on schema public to "ibm-cloud-base-user";
alter default privileges in schema public grant select, insert, update, delete on tables to "ibm-cloud-base-user";
alter default privileges in schema public grant usage, select on sequences to "ibm-cloud-base-user";
alter default privileges in schema public grant execute on functions to "ibm-cloud-base-user";
commit;
EOF
  # The URL files and the configuration hold these values; nothing reads the copies again.
  rm -f "$BOUNDARY_DIR_CONFIG/database-admin-password" "$BOUNDARY_DIR_CONFIG/database-user-password" "$BOUNDARY_DIR_CONFIG/kms-api-key"
  if [[ $psql_exit -ne 0 ]]; then
    log "ERROR" "Could not connect to the database as admin to set privileges. The reason is in $BOUNDARY_DIR_DATABASE_LOGS/privileges.log on this node."
    exit_script 1
  fi
}

# init_boundary_db runs on every controller. Its exit code is the same for a lost race with another
# controller, for a cluster that is already running and for a real failure, so it is recorded and not acted
# on: wait_for_health decides.
function init_boundary_db {
  local init_exit=0
  sudo -u $BOUNDARY_USER $BOUNDARY_DIR_BIN/boundary database init \
    -skip-auth-method-creation \
    -skip-host-resources-creation \
    -skip-scopes-creation \
    -skip-target-creation \
    -config $BOUNDARY_CONFIG_PATH > "$BOUNDARY_DIR_DATABASE_LOGS/init.log" 2>&1 || init_exit=$?
  log "INFO" "Boundary database init exited $init_exit. Its output is in $BOUNDARY_DIR_DATABASE_LOGS/init.log."
}

function start_enable_boundary {
  sudo systemctl daemon-reload
  sudo systemctl enable boundary
  sudo systemctl start boundary
}

function wait_for_health {
  local attempt
  for attempt in $(seq 1 60); do
    if [[ "$(curl -sk -o /dev/null -w '%%{http_code}' https://127.0.0.1:9203/health)" == "200" ]]; then
      log "INFO" "Boundary controller is healthy."
      return 0
    fi
    sleep 5
  done
  log "ERROR" "Boundary controller did not become healthy within 300 seconds."
  return 1
}

main() {
  log "INFO" "Beginning custom_data script."
  OS_ARCH=$(detect_architecture)
  log "INFO" "Detected system architecture is '$OS_ARCH'."
  OS_DISTRO=$(detect_os_distro)
  log "INFO" "Detected OS distro is '$OS_DISTRO'."

  log "INFO" "Refusing password logins over SSH"
  configure_sshd

  log "INFO" "Installing $REQUIRED_PACKAGES $ADDITIONAL_PACKAGES"
  install_packages "$OS_DISTRO"

  log "INFO" "Requesting an IAM token"
  IAM_TOKEN="$(get_iam_token)"

  log "INFO" "Installing the IBM Cloud Logs agent"
  install_logs_agent "$OS_DISTRO"

  log "INFO" "Creating Boundary system user and group"
  user_group_create

  log "INFO" "Creating directories for Boundary config and logs"
  directory_create

  log "INFO" "Verifying and installing Boundary"
  checksum_verify "$OS_ARCH"
  install_boundary_binary "$OS_ARCH"

  log "INFO" "Retrieving Boundary secrets from Secrets Manager"
  retrieve_secrets
  unset IAM_TOKEN
  remove_iam_token_request

  log "INFO" "Generating Boundary config file"
  generate_boundary_config

  log "INFO" "Generating Boundary systemd unit file"
  template_boundary_systemd

  log "INFO" "Granting the controller's database user its privileges"
  grant_database_privileges

  log "INFO" "Initializing the Boundary database"
  init_boundary_db

  log "INFO" "Starting Boundary"
  start_enable_boundary

  log "INFO" "Installing the daily TLS certificate check"
  install_tls_refresh

  log "INFO" "Waiting for Boundary to become healthy"
  wait_for_health || exit_script 1

  exit_script 0
}

main "$@"
