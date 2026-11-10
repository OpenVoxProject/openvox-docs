---
layout: default
title: PCP Transport
---

# PCP Transport

The PCP transport lets OpenBolt run tasks, plans, commands, and scripts on
nodes that a Puppet Enterprise (PE) installation manages. OpenBolt sends each
request to the PE orchestrator, and the orchestrator runs it on the nodes.
OpenBolt installs nothing on the nodes.

OpenBolt does not test this transport against a PE installation. Its test suite
simulates the orchestrator.

## Prerequisites

- OpenBolt 9.1.0 or later (use 9.2.0 or later if you use apply blocks)
- A PE installation whose orchestrator the OpenBolt controller can reach, on
  port 8143 by default
- Target nodes that are connected to the PE orchestrator
- A PE user with permission to run tasks
- The `orchestrator_client` Ruby gem on the OpenBolt controller (installed with the package)

## Setup

### The orchestrator_client gem

The OpenBolt packages include the `orchestrator_client` gem, so a package
install needs no extra step.

The `openbolt` gem does not depend on `orchestrator_client`. After you
[install OpenBolt as a gem](bolt_installing.html#install-openbolt-as-a-gem),
install `orchestrator_client` with the `gem` binary of the Ruby that runs
OpenBolt. Without the gem, an action on a PCP target fails with an error that
prints the command with the full path of that binary:

```console
/opt/puppetlabs/bolt/bin/gem install --user-install orchestrator_client
```

### Get an RBAC token

Create a token for the PE user, for example with `puppet-access login` from the
PE client tools. OpenBolt reads the token from `~/.puppetlabs/token`. Set
`token-file` to use a different file.

### Get the PE CA certificate

Copy `/etc/puppetlabs/puppet/ssl/certs/ca.pem` from the PE primary server to
the OpenBolt controller. OpenBolt reads the certificate from that same path.
Set `cacert` to use a different file. On a Windows controller, set `cacert`,
because the default is that POSIX path.

## Configuration

### Inventory setup

Transport and config options go under `config:` in your inventory file:

```yaml
# inventory.yaml
config:
  transport: pcp
  pcp:
    service-url: https://primary.example.com:8143
    cacert: /path/to/ca.pem
    token-file: ~/.puppetlabs/token
targets:
  - node1.example.com
  - node2.example.com
```

The same options can go under `inventory-config:` in `bolt-defaults.yaml`.

To work with more than one PE installation, create a group for each one and set
the `pcp` options per group.

### Target names must match PE certnames

The orchestrator addresses nodes by certname. Use each node's certname as the
target name, or set `host` to the certname:

```yaml
targets:
  - name: nodeA
    config:
      pcp:
        host: node1.dc.example.com
```

### Config option reference

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `cacert` | String | `/etc/puppetlabs/puppet/ssl/certs/ca.pem` | Path to the PE CA certificate. |
| `host` | String | (none) | The node's PE certname, for a target that has a `name` and no `uri`. |
| `job-poll-interval` | Integer | `1` | Seconds between checks of a job's status. |
| `job-poll-timeout` | Integer | `1000` | Seconds to wait for a job to finish. |
| `read-timeout` | Integer | (Ruby's HTTP default, 60 seconds) | Seconds to wait for a response from the orchestrator. |
| `service-url` | String | (from the PE client tools config) | URL of the PE orchestrator. The port defaults to 8143. |
| `task-environment` | String | `production` | PE environment that the orchestrator loads tasks from. |
| `token-file` | String | `~/.puppetlabs/token` | Path to the RBAC token file. |

A relative path in `cacert` or `token-file` starts at the project directory. A
file that you set must exist.

The transport has no CLI flags of its own. Select it with `--transport pcp` or
a `pcp://` target URI.

If the PE client tools are configured on the controller, OpenBolt also reads
`/etc/puppetlabs/client-tools/orchestrator.conf` and
`~/.puppetlabs/client-tools/orchestrator.conf`. The file in the home directory
takes precedence over the global file, and options set in OpenBolt take
precedence over both. Without those files, `service-url` is required.

## PE setup

### Tasks

Deploy every task you run in the PE environment named by `task-environment`.
The PE user needs permission to run those tasks.

When every target of a task run uses the PCP transport, the task only needs to
exist in the PE environment. When some targets use another transport, the task
must also be on OpenBolt's modulepath.

### Commands, scripts, and file uploads

`run_command`, `run_script`, and `upload_file` run as tasks of the
[`puppetlabs-bolt_shim`](https://forge.puppet.com/modules/puppetlabs/bolt_shim)
module. Install the module in the PE environment and give the PE user
permission to run all tasks on all nodes.

> **Caution:** A user who can run the `bolt_shim` tasks can run any command as
> root on the nodes.

### Apply

`apply`, `apply_prep`, and `get_resources` use the tasks of the
[`puppetlabs-apply_helpers`](https://forge.puppet.com/modules/puppetlabs/apply_helpers)
module. Install the module in the PE environment and give the PE user
permission to run its tasks. OpenBolt does not install an agent on PCP targets,
because the nodes already run one.

`apply` requires OpenBolt 9.2.0 or later. With OpenBolt 9.1.0, PE rejects the
run, and `apply` fails on every PCP target. For the cause, see
[puppetlabs/bolt#3326](https://github.com/puppetlabs/bolt/issues/3326).

### Module status

The `bolt_shim` and `apply_helpers` modules are archived by Perforce
and deprecated on the Forge. Their last releases are from 2021, and their
metadata declares support for Puppet 4.7 through 6.

## Operations

```console
bolt task run package action=status name=openssl --targets node1.example.com
bolt command run 'hostname' --targets node1.example.com
bolt script run ./check.sh --targets node1.example.com
bolt file upload ./app.conf /etc/app.conf --targets node1.example.com
```

OpenBolt runs a plan itself, on the controller. PE runs only the tasks that the
plan's steps start on PCP targets, which includes the tasks behind commands,
scripts, file uploads, and `apply`. A plan that PE runs is a different feature
of PE.

When a plan uses PCP targets, OpenBolt registers the plan with the orchestrator
and reports its result when the plan ends. The values of sensitive plan
parameters are not sent.

## Limitations

1. **No file downloads.** `download_file` returns an error for PCP targets.

2. **No `run_task_with`.** The function raises an error for PCP targets.

3. **No environment variables.** Commands and scripts that set environment
   variables fail.

4. **No `run-as`.** The option has no effect.

5. **No sensitive task output.** The orchestrator does not store sensitive
   values. A task result contains a `_sensitive` key, but its value cannot be
   unwrapped.

6. **Scripts need `bolt_shim` 0.4.0 on nodes with a `noexec` `/tmp`.** Earlier
   versions of the module run the script from the system's temporary
   directory.

7. **Large requests need orchestrator memory.** `apply` sends plugins and
   catalogs through the orchestrator. Large ones can require a larger Java heap
   for the PE orchestration services.
