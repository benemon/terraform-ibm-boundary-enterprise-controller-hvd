# Certificate rotation

The controllers read the TLS certificate and private key from the Secrets Manager secret in `sm_boundary_tls_crn`.

Each controller checks that secret once a day and, when the certificate has changed, replaces its files and reloads Boundary. Boundary serves the new certificate without restarting. Update the secret and the controllers follow within a day; a public certificate that Secrets Manager renews needs nothing.

To apply a new certificate at once, on each controller:

```shell
sudo systemctl start boundary-tls-refresh.service
```
