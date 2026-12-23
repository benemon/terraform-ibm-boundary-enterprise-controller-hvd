# Version upgrades

See the [Boundary release notes](https://developer.hashicorp.com/boundary/docs/release-notes) before upgrading. Boundary migrates its database offline: every controller is stopped for the migration, and the Boundary API is unavailable until the first upgraded controller starts. Sessions that are already running continue.

1. Back up the database.

1. Set `boundary_version` and apply. Nothing changes yet: a running controller keeps the version it booted with.

1. Stop Boundary on every controller:

   ```shell
   sudo systemctl stop boundary
   ```

1. Replace one controller:

   ```shell
   terraform apply -replace='module.boundary.ibm_is_instance.controller[0]'
   ```

   Its startup script ends with an error, because Boundary does not start against the old schema.

1. On that controller, migrate the database and start Boundary:

   ```shell
   sudo sh -c 'sudo -u boundary boundary database migrate -config /etc/boundary.d/controller.hcl > /var/log/boundary-database/migrate.log 2>&1'
   sudo systemctl start boundary
   ```

   The output is kept in a directory that only root reads and that is not sent to Cloud Logs: Boundary prints the database URL, with its password, when it cannot connect.

1. Replace the other controllers, one at a time.

1. Upgrade the workers with the worker module.

A controller of the earlier version does not start against the migrated database.
