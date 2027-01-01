---
layout: default
title: Choria Transport
---

# Choria Transport

The Choria transport lets OpenBolt communicate with nodes via
[Choria's](https://choria.io/) NATS pub/sub messaging infrastructure instead
of SSH or WinRM. Rather than opening direct connections to each node, OpenBolt
publishes RPC requests to a NATS message broker, and Choria agents running on
target nodes pick them up, execute the requested action, and reply.

Commands, scripts, tasks, file uploads and downloads, apply blocks, and plans
run over the transport. See [Operations](#operations) and
[Running plans](#running-plans).

Key components:

- **NATS broker**: Message middleware that routes requests and replies
- **Choria Server**: Runs on each managed node, hosts the Choria agents
- **Choria agents**: Plugins that perform actions, such as running a command or
  a task

The transport uses the `choria-mcorpc-support` Ruby gem as its client library.
For how the transport works inside, see the
[developer documentation](https://github.com/openvoxproject/openbolt/blob/main/developer-docs/choria/choria-transport-dev.md).

## Prerequisites

- A working Choria cluster with a NATS broker
- Choria Server running on each target node
- A Choria client config file on the OpenBolt controller
- A user other than root on the OpenBolt controller, with a Puppet CA-signed
  certificate. The Choria client library refuses to run as root, and each
  target then fails with kind `bolt/choria-rpc-failed`. A Windows controller
  cannot use the transport. See [Client setup](#client-setup) below.
- At least one of the supported Choria agents installed on target nodes. Choria
  installs none of them by default. See [Choria agents](#choria-agents).
  - **bolt_tasks** for `run_task`, the default Choria agent for tasks. It needs
    an OpenVox/Puppet Server.
  - **shell** (version 1.2.1 or later) for `run_command`, `run_script`, and
    `run_task` with `task-agent: shell`
  - **file_transfer** (version 1.1.0 or later) for `upload` and `download`.
    Its client library is also needed on the OpenBolt controller.
  - **openbolt_apply** (version 1.1.0 or later), together with the OpenVox
    agent, for apply blocks, `apply_prep`, and `get_resources`

To install the Choria broker and the Choria server on each node with Puppet,
follow the [Choria deployment guide](https://choria.io/docs/deployment/).

## Client setup

The user who runs OpenBolt needs a certificate that the Puppet CA signed and a
Choria client config file. The certificate can be the host's own Puppet
certificate or a certificate for the user.

### Use the host's Puppet certificate

Name the certificate with `mcollective-certname`, and set the paths of its
files:

```yaml
config:
  transport: choria
  choria:
    mcollective-certname: primary.example.com
    ssl-cert: /etc/puppetlabs/puppet/ssl/certs/primary.example.com.pem
    ssl-key: /etc/puppetlabs/puppet/ssl/private_keys/primary.example.com.pem
    ssl-ca: /etc/puppetlabs/puppet/ssl/certs/ca.pem
```

The user needs read access to these files. Without `mcollective-certname`, the
client identifies the user as `<username>.mcollective`, where `<username>` is
the value of `USER`. That name does not match the certificate, and
authentication fails.

The Choria servers must also accept the name of the certificate. By default,
their `plugin.choria.security.certname_whitelist` setting accepts names that
end in `.mcollective` or `.choria`. Add a pattern for the controller alone,
since every certificate of the CA with a matching name passes this check:

```yaml
# Hiera
mcollective_choria::config:
  security.certname_whitelist: "/\\.mcollective$/, /\\.choria$/, /^primary\\.example\\.com$/"
```

`smart_proxy_openbolt` sets these options by default, from the host's Puppet
certificate that the smart proxy already uses for HTTPS.

### Create a certificate for the user

A certificate named `<username>.mcollective` needs none of these settings.
Generate it on the OpenVox/Puppet Server:

```bash
sudo puppetserver ca generate --certname <username>.mcollective
```

Copy `certs/<username>.mcollective.pem`,
`private_keys/<username>.mcollective.pem`, and `certs/ca.pem` from
`/etc/puppetlabs/puppet/ssl` on the server to the same paths under
`~/.puppetlabs/etc/puppet/ssl` of the user. Make the private key readable only
by the user.

### Client config file

Create `~/.choriarc` with the address of the broker and the plugin directory
of the Choria Puppet module as `libdir`:

```ini
connector = nats
libdir = /opt/puppetlabs/mcollective/plugins
logger_type = console
loglevel = warn
securityprovider = choria
plugin.choria.middleware_hosts = broker.example.com:4222
```

For a certificate of the user, add its name and the paths of its files:

```ini
identity = <username>.mcollective
plugin.security.provider = file
plugin.security.file.certificate = ~/.puppetlabs/etc/puppet/ssl/certs/<username>.mcollective.pem
plugin.security.file.key = ~/.puppetlabs/etc/puppet/ssl/private_keys/<username>.mcollective.pem
plugin.security.file.ca = ~/.puppetlabs/etc/puppet/ssl/certs/ca.pem
```

With these lines, `choria ping` lists each node that answers, on a controller
that has the `choria` command.

## Configuration

### Inventory setup

Transport and config options go under `config:` in your inventory file:

```yaml
# inventory.yaml
config:
  transport: choria
  choria:
    config-file: /home/user/.choriarc
targets:
  - uri: choria://node1.example.com
  - uri: choria://node2.example.com
    config:
      choria:
        collective: production
        command-timeout: 120
```

A `config` section under a target sets options for that target alone. Without
an inventory file, select the transport with `--transport choria` or a
`choria://` target URI.

Option values can differ between targets, except the connection options
`brokers`, `config-file`, `mcollective-certname`, `ssl-ca`, `ssl-cert`, and
`ssl-key`. These apply to the whole run, and OpenBolt reads them from the first
Choria target it contacts.

Give each Choria node one target. Two targets that name the same node are not
a valid inventory configuration.

Without the `config-file` option, OpenBolt uses the first readable file of
`~/.choriarc`, `~/.mcollective`, `/etc/choria/client.conf`,
`/usr/local/etc/choria/client.conf`, `/etc/puppetlabs/mcollective/client.cfg`,
`/etc/mcollective/client.cfg`, and `/usr/local/etc/mcollective/client.cfg`.

### Target names must match Choria identities

The transport uses the target's hostname as a Choria identity filter. This
**must match the node's Choria identity exactly**, which is typically the
FQDN shown by `choria ping`.

If a target name does not match, the target fails after `rpc-timeout` with
kind `bolt/choria-no-response`.

If you want short names, use `name` with the `host` config to specify the
Choria identity separately:

```yaml
targets:
  - name: nodeA
    config:
      choria:
        host: node1.dc.example.com
```

### Config option reference

| Option | CLI Flag | Type | Default | Description |
|--------|----------|------|---------|-------------|
| `apply-timeout` | `--choria-apply-timeout` | Integer | `3600` | Seconds to wait for the run of an apply block, `apply_prep`, or `get_resources` to complete. |
| `broker-timeout` | `--choria-broker-timeout` | Integer | `30` | Seconds to wait for the TCP connection to a Choria broker. |
| `brokers` | `--choria-brokers` | String or Array | (auto-discovered) | Choria broker addresses in `host` or `host:port` format (comma-separated for multiple). Port defaults to 4222 if omitted. Do not use the `nats://` prefix. When not provided, the Choria client checks the config file, then SRV records, then falls back to `puppet:4222`. Multiple servers provide failover. The option has no effect in a federated client config that finds its federation brokers. |
| `cleanup` | `--[no-]cleanup` | Boolean | `true` | Clean up temp directories after operations. Set to `false` for debugging. See [What stays on a node](#what-stays-on-a-node). |
| `collective` | `--choria-collective` | String | (from config file) | Choria collective to route messages through. Per-target. |
| `command-timeout` | `--choria-command-timeout` | Integer | `60` | Seconds to wait for commands and scripts to complete. |
| `config-file` | `--choria-config-file` | String | (auto-detected) | Path to a Choria/MCollective client config file. |
| `extensions` | | Array | (none) | File extensions that Windows targets run in addition to `.ps1`, `.rb`, and `.pp`. See [Windows targets](#windows-targets). |
| `file-transfer-timeout` | | Integer | `300` | Seconds to wait for targets to respond to each request of a file transfer, or of an apply that sends its files or fetches its output. A value under 120 counts as 120. |
| `host` | | String | (from URI) | Target's Choria identity (FQDN). Overrides the hostname from the URI. |
| `interpreters` | | Hash | (none) | File extension to interpreter mapping, for example `{".rb": "/usr/bin/ruby"}`. An entry can make OpenBolt refuse a task through the bolt_tasks agent. See [Tasks that the bolt_tasks agent cannot run](#tasks-that-the-bolt_tasks-agent-cannot-run) below. |
| `mcollective-certname` | `--choria-mcollective-certname` | String | (auto) | Override the MCollective certname for Choria client identity. See [Client setup](#client-setup) above. |
| `message-data-size` | | Integer | `512` | File content per Choria message, in KiB, for uploads, downloads, and applies. The default is half the broker's 1 MiB message limit, which has no setting. |
| `puppet-environment` | `--choria-puppet-environment` | String | `production` | Environment of the OpenVox/Puppet Server that the bolt_tasks agent downloads tasks from. |
| `rpc-timeout` | `--choria-rpc-timeout` | Integer | `30` | Seconds to wait for replies to individual RPC calls. |
| `run-as` | `--run-as` | String | (none) | User to run as on POSIX targets. See [Running as another user](#running-as-another-user). |
| `run-as-command` | | Array | (none) | Command that switches to the `run-as` user in place of sudo. OpenBolt appends the user and then the command to run. |
| `ssl-ca` | `--choria-ssl-ca` | String | (from config file) | CA certificate path for TLS. |
| `ssl-cert` | `--choria-ssl-cert` | String | (from config file) | Client certificate path for TLS. |
| `ssl-key` | `--choria-ssl-key` | String | (from config file) | Client private key path for TLS. |
| `sudo-executable` | `--sudo-executable` | String | (none) | Executable to run in place of `sudo` when switching to the `run-as` user. Experimental. |
| `task-agent` | `--choria-task-agent` | String | `bolt_tasks` | Choria agent for task execution: `bolt_tasks` or `shell`. The flag works with every command, `bolt plan run` included. |
| `task-timeout` | `--choria-task-timeout` | Integer | `300` | Seconds to wait for task execution to complete. |
| `tmpdir` | `--tmpdir` | String | `/tmp` or `C:\Windows\Temp` | Base path for temp directories on remote nodes. An apply uses it as the temp directory of its run. Must be absolute. Must exist on POSIX targets, and for an apply on Windows targets too. |
| `upload-batch-size` | | Integer | `256` | Number of targets that receive a file chunk at the same time during an upload or an apply. |

**CLI flag precedence:** A value from the inventory, for a group or a target,
takes precedence over a CLI flag. For targets that are not in an inventory
file, the CLI flags apply. The Choria config file has the lowest precedence,
and it has values only for `brokers`, the SSL options, and `collective`.

**SSL options:** If you provide any of `ssl-ca`, `ssl-cert`, or `ssl-key`,
you must provide all three. Partial SSL configurations are rejected during
validation.

### What happens at a timeout

| Choria agent | Timeout | Result | What happens on the node |
|--------------|---------|--------|--------------------------|
| shell | `command-timeout`, or `task-timeout` for a task | Kind `bolt/choria-command-timeout` | The shell agent tries to stop the command. The stop can miss a command that runs behind a shell or sudo, a task that reads its input from stdin keeps running, and the stop has no effect on a Windows target. |
| bolt_tasks | `task-timeout` | Kind `bolt/choria-task-timeout` | Nothing. The task keeps running. |
| openbolt_apply | `apply-timeout` | Kind `bolt/choria-apply-timeout` | The openbolt_apply agent stops the run. Commands that the run started can keep running. |
| file_transfer | `file-transfer-timeout` for each request | Kind `bolt/choria-no-response` for a target that does not answer in time | The transfer ends for that target, and OpenBolt asks it to remove a partial upload. |

### What stays on a node

| Choria agent | Stays with `cleanup: false` | Stays in any case |
|--------------|------------------------------|-------------------|
| shell | The temp directory `<tmpdir>/bolt-choria-<uuid>` with the script or the task files, and the job directory of each job, which contains the command and its output | The job directory of a job that timed out or whose node stopped answering |
| openbolt_apply | The job directory, which contains the catalog of the target, except after a timeout | The job directory of a run that OpenBolt did not see end, for example after Ctrl+C |
| bolt_tasks | The spool directory of each task run | The same, since `cleanup` has no effect on the bolt_tasks agent |
| file_transfer | Nothing | A `.file_transfer-<token>` file beside the destination of an interrupted transfer, which is safe to remove |

The directories are in these places:

- Job directories of the shell agent: `/var/run/mcollective-shell/<handle>`,
  or `C:/ProgramData/mcollective-shell/<handle>` on Windows. OpenBolt cannot
  remove them on a node that sets a custom `plugin.shell.state_path`.
- Job directories of the openbolt_apply agent:
  `/opt/puppetlabs/mcollective/openbolt_apply-jobs/<job>`, or
  `%ALLUSERSPROFILE%\PuppetLabs\choria\openbolt_apply-jobs\<job>` on Windows
- Spool directories of the bolt_tasks agent:
  `/opt/puppetlabs/mcollective/tasks-spool/<task id>`, or
  `%ALLUSERSPROFILE%\PuppetLabs\choria\tasks-spool\<task id>` on Windows

A spool directory of the bolt_tasks agent contains the input of a task that
uses the `stdin`, `both`, or `powershell` input method, with Sensitive values
in clear text. Neither the bolt_tasks agent nor OpenBolt removes it. On a POSIX
target, the directory has mode 0750 and belongs to the user of the Choria
server, or to the run-as user of the task. A task with the `environment` input
method gets its parameters as environment variables, and the spool directory
does not contain them.

The Choria server also writes the data of each request that it runs to its
audit log, which the Choria Puppet module enables by default at
`/var/log/choria-audit.log`, or at
`C:/ProgramData/choria/var/log/choria-audit.log` on Windows. The log contains
what OpenBolt sends to the node, in clear text or as base64: the parameters of
each task with its Sensitive values, each command with its environment
variables, the content of each script and uploaded file, and the catalog of
each apply. On a POSIX target, the file has mode 0600 by default.

### Options without effect

| Flag or option | No effect on | Warning |
|----------------|--------------|---------|
| `--tty` | Choria targets, which run commands without a terminal | Yes, except in `bolt plan run` |
| `--concurrency` | The targets of a batch, which run together | Yes, except in `bolt plan run` |
| `--sudo-password`, `--sudo-password-prompt` | Choria targets, since the Choria server runs as root and sudo asks root for no password | Yes, except in `bolt plan run` |
| `--tmpdir`, `tmpdir` | Uploads and tasks through the bolt_tasks agent | Yes |
| `--no-cleanup`, `cleanup: false` | Tasks through the bolt_tasks agent, uploads, and downloads | For tasks only |
| `--run-as`, `run-as` | Applies and Windows targets | For applies only |
| `--sudo-executable`, `sudo-executable`, `run-as-command` | Tasks through the bolt_tasks agent, uploads, and downloads | Yes, with a run-as user |
| An `interpreters` entry for `.rb` files | Applies | Yes |
| `--choria-task-agent`, `task-agent` | Applies | No |

Each warning ends with `[ID: <id>]`. To silence a warning, add its ID to the
`disable-warnings` option in `bolt-project.yaml` or `bolt-defaults.yaml`. See
[Suppress warnings](logs.html#suppress-warnings).

The `port`, `login-shell`, and `script-dir` options and the connection flags
of the other transports, like `--user`, `--password`, and `--private-key`, are
not Choria options. OpenBolt ignores the flags for Choria targets without a
warning. A port in a `choria://` URI has no effect, since OpenBolt uses only
the host of the URI as the Choria identity.

## Operations

### How targets run together

OpenBolt sends each request to a batch of targets. Targets share a batch when
they have the same collective and the same option values, apart from `host`
and the connection options. The targets of a batch run an operation at the
same time.

The requests of different batches go out one at a time, each with its wait for
the replies. So in a plan, pass all targets to one plan function call. A
`parallelize` block over single Choria targets calls its plan functions once
for each target, so each call is a batch of one target, and the requests of
these batches still go out one at a time.

When a whole batch fails, for example because no broker answers, each of its
targets gets that error as its result, so `_catch_errors` catches it.

### run_command

Requires the **shell agent** (>= 1.2.1) on target nodes.

```bash
bolt command run 'hostname -f' --targets node1.example.com,node2.example.com
```

Commands differ from the SSH and WinRM transports in these ways:

- The shell agent accepts a command of at most 10,240 characters, or about
  3,700 on a Windows target, including what OpenBolt adds for environment
  variables and a run-as user. A longer command fails each target of its
  platform with kind `bolt/choria-command-too-long` before it starts. Run a
  long command as a script, which has no limit like this.
- A command starts in the directory `/`, with stdin closed, with the
  environment of the shell agent, and without a login shell, so shell profiles
  are not read.
- On a POSIX target, the shell agent runs a command that contains shell
  metacharacters through `/bin/sh -c` and any other command directly. On a
  Windows target, it runs each command in
  `powershell.exe -NoProfile -NonInteractive`.
- The `merged_output` of a result is the stdout followed by the stderr, and
  not the order in which the command wrote them.
- The shell agent keeps each command, with the values of its environment
  variables, on the node until OpenBolt removes the job directory, and it
  returns the commands of all jobs to every caller that its policy allows.
  Pass a secret to a script, or to a task that runs through the shell agent,
  instead. Their arguments, environment variables, and parameters do not stay
  in a job directory. An enabled Choria audit log still records them. See
  [What stays on a node](#what-stays-on-a-node) above.

### run_script

Requires the **shell agent** (>= 1.2.1) on target nodes.

```bash
bolt script run ./check_disk.sh --targets node1.example.com
```

The script is uploaded to a temp directory on each target, made executable on
POSIX targets, and run. Temp directories are cleaned up afterward (unless
`cleanup: false`).

To stage a script, or a task that runs through the shell agent, a POSIX target
needs the `base64` command, which coreutils provides on Linux and which macOS
has preinstalled. A file that does not fit in one command reaches the node in
several requests, so a large file is slow to stage.

A script uses the `interpreters` option only when `bolt-project.yaml` turns on
the `script_interpreter` future setting, like with the other transports.

### run_task

Works with either the **bolt_tasks** or **shell** agent.

```bash
# Uses bolt_tasks by default (downloads from OpenVox/Puppet Server)
bolt task run facts --targets node1.example.com

# Use shell agent for local tasks not on the OpenVox/Puppet Server
bolt task run my_project::check --targets node1.example.com --choria-task-agent shell
```

OpenBolt uses the Choria agent that `task-agent` names and does not fall back
to the other one.

If a task is not on the OpenVox/Puppet Server, for example a task of the local
project, set `task-agent` to `shell`. OpenBolt then uploads the task and runs
it through the shell agent, and only the local modulepath matters.

The bolt_tasks agent cannot run every task. See
[Tasks that the bolt_tasks agent cannot run](#tasks-that-the-bolt_tasks-agent-cannot-run).

A remote target can name a Choria target in `run-on`, and the remote task then
runs on that node through the Choria agent that `task-agent` names. With the
default bolt_tasks agent, the remote task has to be on the OpenVox/Puppet
Server.

### Task input and files

Through the shell agent, a task gets its input and its files like with the SSH
and WinRM transports.

Through the bolt_tasks agent:

- The node downloads the task file and each `files` entry from the
  OpenVox/Puppet Server.
- `_installdir` reaches a task only as `PT__installdir` with the `environment`
  and `both` input methods.
- The `environment` and `both` input methods set each `PT_<name>` from the
  text of the value, not from JSON. An undefined value becomes an empty string.

### upload / download

Require the **file_transfer agent** (>= 1.1.0) on target nodes and its client
library on the OpenBolt controller. See [Choria agents](#choria-agents) below.

```bash
bolt file upload ./app.tar /opt/app/app.tar --targets node1.example.com,node2.example.com
bolt file download /var/log/app.log ./logs --targets node1.example.com,node2.example.com
```

Files travel in chunks of `message-data-size` KiB, so there is no size limit.
A transfer is far slower than a file server download and is meant for smaller
files. A directory is sent as a tree. A download writes each target's copy
under `<destination>/<target name>/`, as other transports do.

The path on the target must be absolute, with no `.` or `..` component and no
doubled separator, or the file_transfer agent on the node refuses it. On a
Windows target, the last component of a destination cannot contain a colon, a
reserved device name such as `CON`, or a trailing dot or space.

An upload gives each file, and each directory of a tree, the mode of its
source. Inside a directory tree, an upload sends a link to a file as the file
it points at, and it skips a link to a directory and every other special entry
with a warning.

### apply, apply_prep, and get_resources

Require the **openbolt_apply** Choria agent (>= 1.1.0) and the OpenVox agent on
target nodes. See [Choria agents](#choria-agents) below.

```bash
bolt apply manifest.pp --targets node1.example.com,node2.example.com
```

Apply blocks, `apply_prep`, `get_resources`, `bolt apply`, `bolt lookup`, and
the `resources` steps of a YAML plan work on Choria targets. They also work
while the OpenVox/Puppet Server is down, since OpenBolt compiles the catalog
on the controller and sends the plugins itself.

`apply_prep` installs nothing on a Choria target and runs no `puppet_library`
plugin hook there. It gathers facts and adds the `puppet-agent` feature to
each target whose facts it gathered.

## Running plans

OpenBolt plans run in full over the Choria transport, and a plan can mix
Choria targets with targets of other transports. Each plan function that works
on targets needs this Choria agent:

| Plan function | Choria agent |
|---------------|--------------|
| `run_command`, `run_script` | shell |
| `run_task`, `run_task_with` | bolt_tasks, or shell with `task-agent: shell` |
| `upload_file`, `write_file`, `download_file` | file_transfer |
| Apply blocks, `apply_prep`, `get_resources`, and the `resources` steps of a YAML plan | openbolt_apply, with the OpenVox agent |
| `wait_until_available` | rpcutil, which every Choria node has. Each check can wait up to `rpc-timeout` for a target that does not answer. |

For how OpenBolt groups the targets of a plan function call, see
[How targets run together](#how-targets-run-together) above.

### Applies in a plan

The apply of a Choria batch starts once the catalogs of all targets of the
batch have compiled. A target whose catalog fails to compile gets its compile
error, and the other targets of the batch go on.

In an apply block that mixes transports, the result set has the results of the
targets of the other transports first and the Choria targets after them.

### Missing Choria agents and offline targets

A target without the Choria agent that a step needs fails that step with kind
`bolt/choria-agent-not-available`, and the other targets of the batch go on.
The plan then stops with kind `bolt/run-failure`, or `bolt/apply-failure` for an
apply block, unless `_catch_errors` or `catch_errors` catches the error.
`get_resources` has no `_catch_errors` option.

A Choria agent that a plan installs counts from the next step, once the Choria
server has loaded it. A target that does not answer costs each step a wait of
`rpc-timeout`.

## Running as another user

The `run-as` option, or the `--run-as` flag, names the user that an operation
runs as on a POSIX target.

A plan's `_run_as` option takes precedence over `run-as`. The user `root`
means no switch, since the Choria server runs as root. Windows targets do not
apply the user, and OpenBolt does not warn about it.

| Operation | Choria agent | How the user is switched | Options that apply |
|-----------|--------------|--------------------------|--------------------|
| Commands, scripts, and tasks | shell | Through sudo on the node, or through the command that `run-as-command` names | `run-as`, `run-as-command`, `sudo-executable` |
| Tasks | bolt_tasks | The bolt_tasks agent switches to the user | `run-as` |
| Uploads and downloads | file_transfer | The file_transfer agent reads and writes as the user | `run-as` |
| Apply blocks, `apply_prep`, and `get_resources` | openbolt_apply | No switch. They run as the user of the Choria server, and OpenBolt warns. | None |

The bolt_tasks agent cannot start a task for a user who cannot enter its spool
directory. The target then fails after `rpc-timeout` with kind
`bolt/choria-no-response`
([choria-mcorpc-support issue 250](https://github.com/choria-io/choria-mcorpc-support/issues/250)).
Run a task like this with `task-agent: shell`.

A transfer as another user needs a Choria server that runs as root on the
node. A file or directory that an upload creates belongs to the user, who
needs write access to the directory that receives it.

## Streamed output

With `--stream`, or `stream: true` in `bolt-project.yaml`, OpenBolt prints the
output of Choria targets while their jobs run. See
[Stream output](running_bolt_commands.html#stream-output).

| Choria agent | While a job runs | When the job has ended |
|--------------|------------------|------------------------|
| shell | New lines about every second, while at most 48 targets of the batch run | The rest |
| bolt_tasks | New lines about every second | The rest. Output that starts with `{` is printed once, when the task has completed. |
| openbolt_apply | Nothing | All output, once every run of the batch has ended |

OpenBolt logs a warning when more than 48 targets of a batch run a job through
the shell agent.

Each time OpenBolt fetches output, the stdout of a target comes before its
stderr. An unfinished line waits until it is complete, until the job ends, or
until the job times out. When a job times out, the output that it wrote after
OpenBolt last fetched its output is not shown.

## Windows targets

OpenBolt reads the `os.family` fact of each target on first contact. A target
whose fact is `windows` gets PowerShell commands, and every other target gets
POSIX commands. When the fact cannot be read, OpenBolt logs a warning and
treats the target as a POSIX target. A batch can mix POSIX and Windows
targets, and OpenBolt runs the jobs of both platforms together.

A Windows target runs `.ps1`, `.rb`, and `.pp` files, and the file types that
the `extensions` option or the keys of the `interpreters` option add. A file of
another type fails each Windows target of the batch with kind
`puppetlabs.tasks/task_file_error`, while the POSIX targets of the batch still
run it.

A command runs in PowerShell and exits with the exit code of a failing native
program. A command that begins with a `using` statement does not run on a
Windows target. Run it as a script.

These things work like with the WinRM transport:

- Through the shell agent, a script or the file of a task starts by its file
  type.
- A `.ps1` task without an input method gets its parameters by name.
- The execution policy of the machine decides whether a `.ps1` file runs.

An `interpreters` entry starts the file of a task with the entry's program,
except a `.ps1` file that runs in PowerShell. A `.ps1` task that reads its
input from stdin starts with `-ExecutionPolicy Bypass`, and so does every
`.ps1` task that runs through the bolt_tasks agent. A `.ps1` script that the
execution policy stops fails with exit code 1 and a line on stderr about the
execution policy.

Through the shell agent, a task on a Windows target gets the directories of the
OpenVox agent on `PATH` and `RUBYLIB`, and its temp directory on
`PSModulePath`, so that it finds the PowerShell modules among its files. A task
that runs through the bolt_tasks agent does not get this environment.

## Choria agents

Install each Choria agent with its Puppet module, from the Puppet Forge unless
noted. A Choria agent below its minimum version counts as missing, and OpenBolt
logs a warning for it.

```ruby
# Puppetfile
mod 'choria-mcollective_agent_bolt_tasks'
mod 'overlookinfra-mcollective_agent_file_transfer'
mod 'overlookinfra-mcollective_agent_openbolt_apply'
mod 'mcollective_agent_shell',
  git: 'https://github.com/choria-plugins/shell-agent',
  ref: '1.2.1'
```

```yaml
# Hiera
mcollective::plugin_classes:
  - mcollective_agent_bolt_tasks
  - mcollective_agent_shell
  - mcollective_agent_file_transfer
  - mcollective_agent_openbolt_apply
```

- **[bolt_tasks](https://forge.puppet.com/modules/choria/mcollective_agent_bolt_tasks)**
  is the default Choria agent for tasks. It downloads task files from an
  OpenVox/Puppet Server and runs them. To set the name and the port of the
  server, set `puppetserver_host` and `puppetserver_port` in the
  `mcollective_choria::config` Hiera key. See
  [Using bolt_tasks with an OpenVox/Puppet Server](#using-bolt_tasks-with-an-openvoxpuppet-server)
  below.
- **[shell](https://github.com/choria-plugins/shell-agent)** runs commands and
  scripts, and tasks with `task-agent: shell`. The module on the Puppet Forge
  is older than the version that OpenBolt needs, so the Puppetfile entry
  names the repository on GitHub. Restart `choria-server` on target nodes
  after installing.
- **[file_transfer](https://forge.puppet.com/modules/overlookinfra/mcollective_agent_file_transfer)**
  moves files in chunks for `upload` and `download`. On the OpenBolt
  controller, also set `mcollective_agent_file_transfer::client: true` (or
  `mcollective::client: true`) so that the client library is installed under
  the Choria libdir. Without it, `upload` and `download` fail with kind
  `bolt/choria-file-transfer-library`. The Choria server picks up the
  file_transfer agent without a restart.
- **[openbolt_apply](https://forge.puppet.com/modules/overlookinfra/mcollective_agent_openbolt_apply)**
  runs apply blocks, `apply_prep`, and `get_resources`. It runs on the Ruby of
  the OpenVox agent, so each target also needs the OpenVox agent.

The OpenBolt controller needs no part of the shell and openbolt_apply modules.

### Policies

The Choria server denies every request to a Choria agent without a policy file.
The file_transfer module writes one from `mcollective::policy_default`,
`mcollective::site_policies`, and its own
`mcollective_agent_file_transfer::policies`, for example:

```yaml
mcollective_agent_file_transfer::policies:
  - action: allow
    callers: choria=openbolt.example.net
    actions: "*"
    facts: "*"
    classes: "*"
```

Set the policies of the openbolt_apply agent in
`mcollective_agent_openbolt_apply::policies` in the same way.

A request that a policy denies fails the target with the error kind of its
operation, for example `bolt/choria-rpc-error` for a command and
`bolt/choria-file-transfer-failed` for an upload.

The openbolt_apply agent runs the helper script that a caller puts into a job
with the privileges of the Choria server. So a caller who may call `put` and
`run` can run any Ruby code as root on the node. Grant the openbolt_apply agent
to OpenBolt controllers alone.

## Using bolt_tasks with an OpenVox/Puppet Server

### How bolt_tasks works

The bolt_tasks agent does not receive task files from OpenBolt directly. OpenBolt
sends file metadata (SHA256 hashes, OpenVox/Puppet Server URIs) and the
bolt_tasks agent downloads the files from the OpenVox/Puppet Server itself. This
means:

1. Task modules must be installed on the OpenVox/Puppet Server (in the environment's
   modulepath)
2. Task helper dependencies (like `ruby_task_helper`) must also be on the
   OpenVox/Puppet Server
3. Nodes must be able to reach the OpenVox/Puppet Server. A node uses the
   server that an `_x-puppet._tcp` SRV record in its domain names. Without a
   record like this, it uses the `puppetserver_host` and `puppetserver_port`
   settings of its Choria plugin configuration, which default to `puppet` and
   `8140`. See [Choria agents](#choria-agents) above.

### Modulepath configuration

OpenBolt also needs each task in its own modulepath, to read the metadata of
the task. If you are running on the primary server, the task modules already
exist on disk. Add all server-side module paths to OpenBolt's modulepath:

```yaml
# bolt-project.yaml
name: my_project
modulepath:
  - /etc/puppetlabs/code/environments/production/modules     # Environment modules
  - /etc/puppetlabs/code/modules                             # Base modules shared across environments
  - /opt/puppetlabs/puppet/modules                           # Puppet's vendored core modules (service, facts, etc.)
  - modules                                                  # The project's own modules
```

Server-side paths are listed first so that OpenBolt reads the same module versions
that the bolt_tasks agent will download from the server. When using
`--choria-task-agent shell`, OpenBolt uploads task files directly, so local modules
should take precedence instead. Put `modules` first or omit the server paths.

**Important:** Setting `modulepath` replaces the default (`modules`), so
include `modules` explicitly to keep the project's own modules. Modules that
`bolt module install` puts into `.modules`, and the modules that ship with
OpenBolt, stay available either way.

### Installing task dependencies

Common tasks require helper modules on the OpenVox/Puppet Server:

```bash
# Required by most Ruby-based tasks (including 'facts')
sudo puppet module install puppetlabs-ruby_task_helper

# Required by Python-based tasks
sudo puppet module install puppetlabs-python_task_helper
```

Without these, the download fails, and the target gets kind
`bolt/choria-rpc-error`.

### Tasks that the bolt_tasks agent cannot run

OpenBolt refuses a task that the bolt_tasks agent cannot run as asked:

- A task whose file type has an `interpreters` entry, except a `.ps1` task on
  a Windows target that does not read its input from stdin
- A task whose file list or arguments are longer as JSON than the bolt_tasks
  agent accepts
- A task that takes its input from the environment only and gets a value that
  the bolt_tasks agent would pass as text that is not JSON, like a non-empty
  hash
- A task with a run-as user whose name is longer than the bolt_tasks agent
  accepts, on a POSIX target

The target fails with kind `bolt/choria-unsupported-task` before OpenBolt sends
a request. To run a task like these, set `task-agent` to `shell`.

## Limitations

- No TTY support. Interactive commands do not work.
- OpenBolt cannot run as root or on a Windows controller.
- The bolt_tasks agent needs an OpenVox/Puppet Server and cannot run every
  task.
- A timeout does not always stop the work on the node.
- Some job directories and task input stay on nodes, and the Choria audit log
  records each request.
- Commands have a length limit.
- Large files stage slowly through the shell agent.
- `merged_output` is the stdout followed by the stderr, not interleaved.
- Applies do not switch the user, and `apply_prep` installs nothing.
- Run-as through the bolt_tasks agent fails for some users.
- The shell agent prints live output only while at most 48 targets of a batch
  run.
- An apply prints its output at the end.
- Some options of the other transports have no effect.
- Connection options apply to the whole run.

## Troubleshooting

- `choria ping -I <node>` shows whether a node answers. `<node>` is the node's
  Choria identity.
- `choria req rpcutil agent_inventory -I <node>` lists the Choria agents of a
  node with their versions.
- `--log-level debug` on a `bolt` command prints the steps of the transport,
  like the client config that it loads and the Choria agents that it discovers.
  OpenBolt also writes a debug log to `bolt-debug.log` in the project
  directory.

### Error kinds

Each target that fails gets an error with a kind and a message.

| Kind | When |
|------|------|
| `bolt/choria-agent-not-available` | The target lacks the Choria agent that the operation needs, has it in a version below the minimum, or discovery stopped on the controller |
| `bolt/choria-apply-failed` | The node reports a problem with an apply job, like a refused request, a run that ended without a result, or output that OpenBolt cannot use |
| `bolt/choria-apply-timeout` | The run passed `apply-timeout` |
| `bolt/choria-checksum-mismatch` | The SHA-256 digest of a transferred file or of an apply file differs on the node |
| `bolt/choria-command-timeout` | A command, a script, or a task through the shell agent passed its timeout |
| `bolt/choria-command-too-long` | The command is longer than the shell agent accepts |
| `bolt/choria-config-failed` | The Choria client config does not load, or an SSL file cannot be read |
| `bolt/choria-config-not-found` | No client config file can be read, or the `config-file` cannot be read |
| `bolt/choria-download-failed` | The node refuses the download request to the bolt_tasks agent in its reply, for example for a policy denial. A download that fails on the node gets `bolt/choria-rpc-error`. |
| `bolt/choria-file-transfer-failed` | A transfer fails for a reason without a kind of its own, also for a source that cannot be read on the controller |
| `bolt/choria-file-transfer-library` | The file_transfer client library is missing on the controller, or it is too old |
| `bolt/choria-no-response` | The target does not answer a request in time |
| `bolt/choria-payload-too-large` | An upload request is larger than the broker's 1 MiB message limit, so OpenBolt does not send it. Lower `message-data-size`. |
| `bolt/choria-poll-failed` | The status requests for running jobs keep failing as a whole |
| `bolt/choria-rpc-error` | The node refuses or fails a request, for example for a policy denial |
| `bolt/choria-rpc-failed` | A request fails as a whole on the controller, for example when the client cannot connect to a broker |
| `bolt/choria-task-start-failed` | The bolt_tasks agent refuses to start the task in its reply |
| `bolt/choria-task-timeout` | A task through the bolt_tasks agent passed `task-timeout` |
| `bolt/choria-unsupported-task` | The bolt_tasks agent cannot run the task as asked. See [Tasks that the bolt_tasks agent cannot run](#tasks-that-the-bolt_tasks-agent-cannot-run). |
| `bolt/invalid-env-var-name` | The name of an environment variable, or of a task parameter that becomes one, is not a valid name |
| `bolt/validation-error` | The target has no host, `tmpdir` is relative, or an option has an invalid value |
| `puppetlabs.tasks/task_file_error` | A preparation step fails on the node, or a Windows target does not run the type of the file |

Any other kind that starts with `bolt/choria-` reports a failure inside the
transport or a Choria agent.
