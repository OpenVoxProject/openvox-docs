---
layout: default
title: Applying Puppet code
---

# Applying Puppet code

You can use OpenBolt to apply blocks of Puppet code, called manifest blocks, to
remote targets.

You can create manifest blocks that use existing content from the Forge, or use
a plan to mix procedural orchestration and action with declarative resource
configuration from a block. Most features of the Puppet language are available
in a manifest block: classes, custom resource types, and functions. For
information about what language features aren't supported, see [Manifest block
limitations](#manifest-block-limitations).

On targets that use the [Choria transport](choria-transport.html#apply-apply_prep-and-get_resources),
apply blocks, `bolt apply`, `apply_prep`, and `get_resources` run through the openbolt_apply Choria agent.

> 🔩 **Tip:** If you installed OpenBolt as a Ruby Gem, make sure you have installed
  the core modules required to use the `puppet apply` command. These modules are
  listed in the [OpenBolt GitHub
  repository](https://github.com/OpenVoxProject/openbolt/blob/main/Puppetfile) and you
  can install them using the [module management workflow](modules.html#dependency-management).

📖 **Related information**  

- [Configure OpenBolt to download and install modules](bolt_installing_modules.html#)
- [Modules overview](modules.html)
- [Puppet Forge](https://forge.puppet.com/)

## Applying manifest blocks from the command line

Similar to the [`puppet apply`
command](/openvox/latest/man/apply.html), which applies a
standalone Puppet manifest to a local system, you can use OpenBolt to apply
Puppet manifests to remote targets.

Manifest blocks require facts to compile. When OpenBolt applies Puppet manifests, it
automatically installs the packages necessary to run the apply command and
gathers facts using [facter](/openfact/latest/), making the
facts available to the manifest block. OpenBolt also identifies targets that do not
have the OpenVox agent and runs the [`openvox_bootstrap::install`
task](https://forge.puppet.com/modules/puppet/openvox_bootstrap) to install it.
On targets that use the [Choria transport](choria-transport.html#apply-apply_prep-and-get_resources),
OpenBolt installs nothing, so these targets need the OpenVox agent and the openbolt_apply Choria
agent beforehand.

The task installs the OpenVox 9 agent by default. To install the OpenVox 8 agent
instead, see [Puppet library plugins](using_plugins.html#puppet-library-plugins).

> **Note:** OpenBolt installs the OpenVox agent package to enable the use of Puppet
  code. It does not require setting up a server-agent architecture between the
  remote systems and the local system running OpenBolt.

### Applying manifest files

OpenBolt can apply a manifest from a file by passing an absolute path to the
manifest:

- _\*nix shell command_

  ```console
  bolt apply manifests/server.pp --targets servers
  ```

- _PowerShell cmdlet_

  ```powershell
  Invoke-BoltApply -Manifest manifests/server.pp -Targets servers
  ```

### Applying manifest code

OpenBolt can apply manifest code directly by passing the code to the `execute`
command-line option:

- _\*nix shell command_

  ```console
  bolt apply --execute "file { '/etc/puppetlabs': ensure => present }" --targets servers
  ```

- _PowerShell cmdlet_

  ```powershell
  Invoke-BoltApply -Execute "file { '/etc/puppetlabs': ensure => present }" -Targets servers
  ```

### Definitions and declarations

When applying manifest blocks, it's important to understand the distinction
between _definitions_ and _declarations_.

Definitions, which include class definitions and defined resource types, are
blocks of Puppet code that can be used when called by name. Defining a class or
defined type makes the code available to a catalog, but does not add it to the
catalog. A class or defined type that is not called by name, or _declared_, is
not added to the catalog, and thus none of the code in those definitions will be
applied to the targets.

When you apply a manifest containing only definitions, OpenBolt will issue a helpful
warning to let you know that the apply will do nothing:

```console
$ bolt apply --execute "define bolt { file { 'etc/puppetlabs': ensure => present } }" --targets servers

Manifest only contains definitions and will result in no changes on the targets.
. . .
```

📖 **Related information**  

- [Defining and declaring
  classes](/openvox/latest/lang_classes.html)
- [Defining and declaring defined
  types](/openvox/latest/lang_defined_types.html)

### How manifest blocks are applied

OpenBolt compiles the code in your manifest block into a catalog. OpenBolt compiles code
in the following order:

- Facts gathered from the targets or set in your inventory.
- [`vars`](inventory_files.html) set in your inventory.

Like the code compiled with the `puppet apply` command, all of the variables are
generated. As a result, you can reuse code between OpenBolt and Puppet. OpenBolt then
copies custom module content from the modulepath to the targets and applies the
catalog using Puppet.

After the catalog compiles and is executed successfully on all targets, `bolt
apply` displays the reports generated by applying the catalog on each target.

### Return value

When you run the command, OpenBolt will first install required packages and gather
facts, apply the catalog compiled from the manifest blocks, and then report a
summary of any changes made on the remote systems:

```console
Starting: install puppet and gather facts on target1, target2
Finished: install puppet and gather facts with 0 failures in 3.81 sec
Starting: apply catalog on target1, target2
Started on target1...
Started on target2...
Finished on target1:
  changed: 1, failed: 0, unchanged: 0, skipped: 0, noop: 0
Finished on target2:
  changed: 1, failed: 0, unchanged: 0, skipped: 0, noop: 0
Finished: apply catalog with 0 failures in 4.52 sec
Successful on 2 targets: target1,target2
Ran on 2 targets in 8.42 sec
```

## Applying Puppet code from Puppet Forge modules in a YAML plan

You can apply Puppet code from a module downloaded from the Puppet Forge in a
YAML plan. To apply Puppet code in a YAML plan, use the YAML plan `resources`
step.

To learn more about applying Puppet code in YAML plans, see [Writing YAML
plans](writing_yaml_plans.html#applying-puppet-code-from-puppet-forge-modules).

## Applying manifest blocks from a Puppet plan

You can apply manifest blocks to remote systems during execution of a Puppet
plan using the `apply` function.

Manifest blocks require facts to compile. If your plan includes a manifest
block, use the `apply_prep` function in your plan _before_ your manifest block.
The `apply_prep` function installs the packages necessary to run the apply
command and gathers facts by running
[facter](/openfact/latest/), making the facts available to
the manifest block. The `apply_prep` function also identifies the targets that
do not have the OpenVox agent and runs the [`openvox_bootstrap::install`
task](https://forge.puppet.com/modules/puppet/openvox_bootstrap) to install it.
On targets that use the [Choria transport](choria-transport.html#apply-apply_prep-and-get_resources),
`apply_prep` installs nothing, so these targets need the OpenVox agent and the openbolt_apply Choria
agent beforehand.

The task installs the OpenVox 9 agent by default. To install the OpenVox 8 agent
instead, see [Puppet library plugins](using_plugins.html#puppet-library-plugins).

> **Note:** OpenBolt installs the OpenVox agent package to enable the use of Puppet
  code. It does not require setting up a server-agent architecture between the
  remote systems and the local system running OpenBolt.

### Options

The `apply` function supports the following options:

- `_catch_errors => true` returns a `ResultSet` including failed results, rather
  than failing the plan.

- `_description => <DESCRIPTION>` adds a description to the apply block,
  allowing you to distinguish apply blocks.

- `_noop => true` applies the manifest block in Puppet no-operation mode,
  returning a report of the changes it would make, but takes no action.

- `_puppetdb => <INSTANCE>` names the [OpenVoxDB instance](bolt_connect_puppetdb.html#connecting-to-a-named-openvoxdb-instance)
  that OpenBolt uses while it compiles the manifest block.

- `_required_modules => <MODULES>` limits the module content that OpenBolt copies to the targets, such as
  custom facts and types, to `<MODULES>`, a module name or an array of module names.

- `_run_as => <USER>` applies the manifest block as the specified user. (This
  option is for transports that allow a user to run commands under a different
  username.)
  On targets that use the [Choria transport](choria-transport.html#running-as-another-user), this option
  has no effect, and the manifest block is applied as the user of the Choria server.

```puppet
# Preview installing docker as root on $targets.
apply($targets, _catch_errors => true, _noop => true, _run_as => root) {
    include 'docker'
}
```

### How manifest blocks are applied

OpenBolt compiles the code in your manifest block into a catalog. OpenBolt compiles code
in the following order:

- Facts gathered from the targets or set in your inventory.
- Local variables from the plan.
- [`vars`](inventory_files.html) set in your inventory.

Like the code compiled with the `puppet apply` command, all the variables are
generated. As a result, you can reuse code between OpenBolt and Puppet. OpenBolt then
copies custom module content from the OpenBolt modulepath to the targets and
applies the catalog using Puppet.

After the catalog compiles and is executed successfully on all targets, `apply`
returns the reports generated by applying the catalog on each target.

### Return value

The `apply` function returns a [`ResultSet`
object](bolt_types_reference.html#resultset)
that contains an [`ApplyResult`
object](bolt_types_reference.html#applyresult)
for each target.
When some targets of an apply block use the [Choria transport](choria-transport.html#applies-in-a-plan)
and others do not, the `ResultSet` contains the results of the other targets first.

```puppet
$results = apply($targets) { ... }
$results.each |$result| {
   notice($result.report)
}
```

### Report keys

The [`ApplyResult` object](bolt_types_reference.html#applyresult) includes a
`report` method that returns a hash representation of the
[`Puppet::Transaction::Report`](/openvox/latest/format_report.html)
object. Each property on the object corresponds to a key with the same name in
the report hash. However, not every property is presented in the hash for every
result. Only properties that have a value from the apply are present in the
hash.

For example, to access and print the logs from a report in your plan, you can
access the `logs` key in the report hash:

```puppet
plan example (
  TargetSpec $targets
) {
  # Install the openvox-agent package and gather facts
  $targets.apply_prep

  # Apply Puppet code
  $apply_results = apply($targets) {
    file { '/etc/puppetlabs': 
      ensure => present
    }
  }

  # Print log messages from the report
  $apply_results.each |$result| {
    $result.report['logs'].each |$log| {
      out::message("${log['level'].upcase}: ${log['message']}")
    }
  }
}
```

Running the above plan prints output similar to this:

```console
$ bolt plan run example --targets server
Starting: plan example
Starting: install puppet and gather facts on server
Finished: install puppet and gather facts with 0 failures in 4.01 sec
Starting: apply catalog on server
Finished: apply catalog with 0 failures in 4.59 sec
INFO: Applying configuration version '1612480754'
INFO: Creating state file /tmp/d20210204-3818-1az3s99/var/state/state.yaml
NOTICE: Applied catalog in 0.01 seconds
Finished: plan example in 8.64 sec
```

## Configuring concurrency

Each target requires a separate catalog be compiled with its unique `facts` and
`vars`. The apply action compiles and applies catalogs in parallel on the OpenBolt
host. Concurrency of catalog compilation is controlled by the
`compile-concurrency` config option. This option is limited to twice the number
of threads your CPU can run concurrently. Catalog application, on the other
hand, uses the OpenBolt default thread pool controlled by the `concurrency` option.
On targets that use the [Choria transport](choria-transport.html#how-targets-run-together), the
`concurrency` option does not limit how many targets apply their catalogs at the same time, since
all targets of a batch start their applies together.

## Using Hiera data in a manifest block

Use [Hiera](/openvox/latest/hiera_intro.html) to separate
configuration from context-specific data, where context might be fact-based or the
name of a target.

> **Note:** Only Hiera version 5 is supported in OpenBolt.

Hiera is a key-value configuration data look up system, used for separating data
from Puppet code. You use Hiera data to implicitly override default class
parameters. You can also explicitly look up data from Hiera via the [`lookup`
function](/openvox/latest/function.html#lookup):

```puppet
plan do_thing() {
  apply('localhost') {
    notice("Some data in Hiera: ${lookup('mydata')}")
  }
}
```

Manifest block compilation can access Hiera data that you add to your OpenBolt
configuration. The default location for Hiera config is `<PROJECT DIRECTORY>/hiera.yaml`.
You can change this with the `hiera-config` key in an OpenBolt config file or the
`--hiera-config` CLI option.

Following the Hiera 5 convention, the default data directory is relative to
`hiera.yaml` at `<PROJECT DIRECTORY>/data`. For configuration file examples, see [Configuring
Hiera](/openvox/latest/hiera_config_yaml_5.html). OpenBolt
will not automatically load any Hiera data from this directory. If you want to load data from a
data file you must set the relevant paths in your Hiera config.

> **Note**: The target name is made available to Hiera as `trusted.certname`. You can learn more about
  [interpolating variables into Hiera config
  here](/openvox/latest/hiera_merging.html#interpolate-a-puppet-variable).

If a custom data provider is used, such as `hiera-eyaml`, which allows you to
encrypt your data, the gem dependencies must be available to OpenBolt. See [Install
gems with OpenBolt packages](bolt_installing.html#).

[Hiera interpolations](/openvox/latest/hiera_merging.html#interpolation)
are not supported in OpenBolt outside of apply blocks, because Hiera data is looked up per-target and
plans do not run in a per-target context. If you want to use Hiera to look up data outside of an apply
block, you can use a [plan hierarchy](#using-hiera-data-in-a-manifest-block).

## Puppet log functions in OpenBolt

You can use Puppet log functions in plans, but OpenBolt log levels do not map
directly to Puppet log levels. For example, a `notice` function in a plan logs
at the `info` level in OpenBolt. Log levels map as follows:

| Puppet log level | OpenBolt log level |
| --- | --- |
| `debug` | `trace` |
| `info` | `debug` |
| `notice` | `info` |
| `warning` | `warn` |
| `err` | `error` |
| `alert` | `error` |
| `emerg` | `fatal` |
| `crit` | `fatal` |

📖 **Related information**  

- [Configuring OpenBolt](configuring_bolt.html)

## Available plan functions

In addition to the standard Puppet functions available to a catalog, such as
`lookup()`, you can use the following OpenBolt functions in a manifest block:

- [`puppetdb_query`](plan_functions.html#puppetdb_query)
- [`puppetdb_facts`](plan_functions.html#puppetdb_fact)
- [`facts`](plan_functions.html#facts)
- [`vars`](plan_functions.html#vars)

## Manifest block limitations

Exported resources are not supported in manifest blocks. You must pass exported
resources directly instead of exporting and collecting them from OpenVoxDB. If
you need to interact with resources managed during a normal run, use the
[`puppetdb_query` function](plan_functions.html#puppetdb_query).

In addition, the following top-level variables, which exist in normal catalog
compilation, are not included during manifest block compilation:

- `$server_facts`
- OpenVox Server variables like `$servername`
- `$environment`

You can optionally set these from a target's `vars`, but they don't have
defaults in OpenBolt.

## Examples

### Create a sample manifest for nginx on Linux

Create a manifest that sets up a web server with nginx, and run it as a plan.

1. Go to the `site-modules` directory in the default OpenBolt project directory:
    `~/.puppetlabs/bolt/site-modules`

1. Create a module named profiles.
    - If you use the Puppet Development Kit: `pdk new module profiles`
    - Otherwise create `~/.puppetlabs/bolt/site-modules/profiles`

1. Add a `plans` directory to the profiles module.

1. In the plans directory, create a manifest file called `nginx_install.pp` and
    add the following code:

    ```puppet
    plan profiles::nginx_install(
         TargetSpec $targets,
         String $site_content = 'hello!',
       ) {

         # Install the openvox-agent package if Puppet is not detected.
         # Copy over custom facts from the OpenBolt modulepath.
         # Run the `facter` command line tool to gather target information.
         $targets.apply_prep

         # Compile the manifest block into a catalog
         apply($targets) {
           if($facts['os']['family'] == 'redhat') {
             package { 'epel-release':
               ensure => present,
               before => Package['nginx'],
             }
             $html_dir = '/usr/share/nginx/html'
           } else {
             $html_dir = '/var/www/html'
           }

           package {'nginx':
             ensure => present,
           }

           file {"${html_dir}/index.html":
             content => $site_content,
             ensure  => file,
           }

           service {'nginx':
             ensure  => 'running',
             enable  => 'true',
             require => Package['nginx']
           }
         }
       }
    ```

1. Run the plan on a target:

    ```console
    bolt plan run profiles::nginx_install --targets mytarget.mydomain
    ```

1. In a web browser, open `mytarget.mydomain`. The page displays the text
    `hello!`

> 🔩 **Tip:** For complex web server deployments, consider adding the
  [puppet-nginx](https://forge.puppet.com/puppet/nginx) module.

📖 **Related information**  

- [NGINX](https://www.nginx.com/resources/glossary/nginx/)
- [Specify targets](running_bolt_commands.html)
- [OpenBolt Projects](projects.html)


### Create a plan for IIS on Windows

Create a manifest that sets up a web server with IIS and run it as a plan.

1. Create a directory to use as your OpenBolt project or use an existing directory.
1. Convert the directory into an OpenBolt project named 'profiles' by running `bolt project init
   profiles`, or `New-BoltProject -Name profiles` if you're using PowerShell.
1. Add the `puppetlabs-iis` module to your `bolt-project.yaml` under the `modules` key:

   ```yaml
   modules:
     - name: puppetlabs-iis
       version_requirement: 4.3.2
   ```

1. Run `bolt module install` or `Install-BoltModule` if you're using PowerShell.
1. Create a new Puppet language plan inside your project by running
   `bolt plan new profiles` or `New-BoltPlan -Name profiles -Pp` on PowerShell. This creates a `plans/`
   directory in your OpenBolt project, and a file named `init.pp` inside that directory with some basic
   commands.
1. Replace the contents of `<PROJECT DIRECTORY>/plans/init.pp` with this plan:

   ```puppet
   plan profiles(
        TargetSpec $targets,
        String $site_content = 'hello!',
   ) {

     # Install the openvox-agent package if Puppet is not detected. 
     # Copy over custom facts from the OpenBolt modulepath.
     # Run the `facter` command line tool to gather target information.
     $targets.apply_prep

     # Compile the manifest block into a catalog
     return apply($targets, '_catch_errors' => true) {
       $iis_features = ['Web-WebServer','Web-Scripting-Tools']

       iis_feature { $iis_features:
         ensure => 'present',
       }

       # Delete the default website to prevent a port binding conflict.
       iis_site {'Default Web Site':
         ensure  => absent,
         require => Iis_feature['Web-WebServer'],
       }

       iis_site { 'minimal':
         ensure          => 'started',
         physicalpath    => 'c:\\inetpub\\minimal',
         applicationpool => 'DefaultAppPool',
         require         => [
           File['minimal'],
           Iis_site['Default Web Site']
         ],
       }

       file { 'minimal':
         ensure => 'directory',
         path   => 'c:\\inetpub\\minimal',
       }

       file { 'content':
         ensure  => 'file',
         path    => 'c:\\inetpub\\minimal\\index.html',
         content => $site_content,
       }
     }
   }
   ```

   This plan uses the `apply` function to apply a manifest to targets. The manifest uses the
   [puppetlabs-iis module](https://forge.puppet.com/modules/puppetlabs/iis) to set up an IIS
   server on the targets.
1. Run the plan on a target:
   _\*nix shell command:_

   ```console
   bolt plan run profiles --targets winrm://mytarget.mydomain
   ```

   _PowerShell cmdlet:_

   ```console
   Invoke-BoltPlan -Name profiles -Targets winrm://mytarget.mydomain
   ```

1. In a web browser, open `mytarget.mydomain`. The page displays the text
    `hello!`

📖 **Related information**  

- [IIS](https://www.iis.net)
- [Specify targets](running_bolt_commands.html)
- [OpenBolt projects](projects.html)
- [Puppet language plans](writing_plans.html)
- For information on how OpenBolt loads the modulepath, see [Modules overview](modules.html#modulepath).
- To learn more about using Puppet device modules, see [Running OpenBolt on network
  devices](running_bolt_network.html#-using-puppet-network-device-modules-from-an-apply-block)
