# Boundary configuration settings

The startup script, [boundary_custom_data.sh.tpl](../templates/boundary_custom_data.sh.tpl), writes the controller's configuration file when a controller first boots. Some values come from this module's inputs, some from resources the module creates, and some are worked out on the node.

The controllers hold no data: it is in the database and in Key Protect. Change a setting by changing the input and replacing each controller in turn, not by editing the file on a running node. Edit a node only to test something before making the change in code.

```shell
terraform apply -replace='module.boundary.ibm_is_instance.controller[0]'
```

Wait for the replaced controller to report healthy on the load balancer before replacing the next.

## Settings reference

The [controller configuration reference](https://developer.hashicorp.com/boundary/docs/configuration/controller) lists every setting, its description and its default. To change one, look for an input for it in [variables.tf](../variables.tf). For a setting with no input, supply your own startup script through `custom_install_template`; see [Deployment customizations](./boundary-deployment-customizations.md#custom-startup-script).

## Where to look in the code

In [compute.tf](../compute.tf), the `user_data_args` map holds the values passed to the startup script. In the script, the `generate_boundary_config` function writes `/etc/boundary.d/controller.hcl`.
