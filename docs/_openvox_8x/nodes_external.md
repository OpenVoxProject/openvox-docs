---
layout: default
title: "Writing external node classifiers"
---

[environment]: ./environments_about.html
[node definition]: ./lang_node_definitions.html
[main manifest]: ./dirs_manifest.html
[base modulepath]: dirs_modulepath.html#the-base-modulepath
[plain.rb]: https://github.com/OpenVoxProject/openvox/blob/main/lib/puppet/indirector/node/plain.rb

An external node classifier (ENC) is an arbitrary script or application which can tell Puppet which classes a node should have. It can replace or work in concert with the `node` definitions in the main site manifest (`site.pp`).

## When to use an ENC

If you only need to give each node a role, [assign roles with Hiera](roles_and_profiles_example.html#assign-the-role-to-nodes). That keeps classification in your control repository.

Use an ENC when:

* The server must choose each node's [environment][], whatever environment the agent requests. Hiera and node definitions can't do this.
* The classification data lives outside the control repository, for example in an inventory or provisioning system.

Before you write an ENC, check whether a tool you already run includes one, as [Foreman](https://theforeman.org) does. A small site can use the [file-backed example](#example-a-file-backed-enc) on this page.

## What is an ENC?

An external node classifier is an executable that OpenVox Server or puppet apply can call; it doesn't have to be written in Ruby. Its only argument is the name of the node to be classified, and it returns a YAML document describing the node.

Inside the ENC, you can reference any data source you want, including [PuppetDB](/openvoxdb/latest). But from Puppet's perspective, it just puts in a node name and gets back a hash of information.

The node name is all an ENC receives: it can't see the node's facts or its trusted data, such as certificate extensions.

To classify on trusted data, write a node terminus in Ruby instead. Start from [`plain.rb`][plain.rb], save it as `lib/puppet/indirector/node/<NAME>.rb` in a module in a global module directory (see [the base modulepath][base modulepath]), and set `node_terminus` to `<NAME>`.

A terminus reads trusted data with `Puppet.lookup(:trusted_information) { Puppet::Context::TrustedInformation.local(node) }`. It receives facts only while a catalog compiles, not when the agent first requests its node, so don't choose an environment from facts.

ENCs can co-exist with standard node definitions in `site.pp`, and the classes declared in each source are merged together.

### How merging works

Every node always gets a **node object** (which might be empty or might contain classes, parameters, and an environment) from the configured `node_terminus`.
(This setting takes effect where the catalog is compiled; on OpenVox Server when using an agent/server arrangement, and on the node itself when using puppet apply. The default node terminus is `plain`, which returns an empty node object; the `exec` terminus calls an ENC script to determine what should go in the node object.)
Every node **might** also get a [node definition][] from the [main manifest][].

When compiling a node's catalog, Puppet includes **all** of the following:

* Any classes specified in the node object it received from the node terminus
* Any classes or resources which are in the site manifest but outside any node definitions
* Any classes or resources in the most specific node definition in site.pp that matches the current node (if site.pp contains any node definitions)
  * Note 1: If site.pp contains at least one node definition, it **must** have a node definition that matches the current node; compilation fails if a match can't be found.
  * Note 2: If the node name resembles a dot-separated fully qualified domain name, Puppet makes multiple attempts to match a node definition, removing the right-most part of the name each time. Thus, Puppet would first try `agent1.example.com`, then `agent1.example`, then `agent1`. This behavior isn't mimicked when calling an ENC, which is invoked only once with the agent's full node name.
  * Note 3: If no matching node definition can be found with the node's name, Puppet tries one last time with a node name of `default`; most users include a `node default {}` statement in their site.pp file. This behavior isn't mimicked when calling an ENC.


## Considerations and differences from node definitions

* The YAML returned by an ENC isn't an exact equivalent of a node definition in `site.pp` --- it can't declare individual resources, declare relationships, or do conditional logic.
  The only things an ENC can do are **declare classes, assign top-scope variables, and set an environment.** This means an ENC is most effective if you've done a good job of separating your configurations out into classes and modules.
* An ENC can set an [environment][] for a node, overriding whatever environment the node requested.
* Even if you aren't using node definitions, you can still use site.pp to do things like set global resource defaults.
* Unlike regular node definitions, where a node can match a less specific definition if an exactly matching one isn't found (depending on Puppet's `strict_hostname_checking` setting), an ENC is called only once, with the node's full name.


## Connecting an ENC

To tell OpenVox Server to use an ENC, you need to set two [settings](./config_about_settings.html) in the OpenVox server's `puppet.conf` file: `node_terminus` has to be set to "exec", and `external_nodes` must have the path to the executable.

```ini
[server]
  node_terminus = exec
  external_nodes = /usr/local/bin/puppet_node_classifier
```

### Related topics

* [`node_terminus`](./configuration.html#node_terminus)
* [`external_nodes`](./configuration.html#external_nodes)


## ENC output format

ENCs must return either a [YAML](http://www.yaml.org) hash or nothing. This hash can contain `classes`, `parameters`, and `environment` keys, and each one is optional. ENCs should exit with an exit code of 0 when functioning normally; any other exit code fails the node lookup, with the ENC's output in the error message.

If an ENC returns nothing, the catalog compilation fails with a "could not find node" error, and the node is unable to retrieve configurations.

### Classes

If present, the value of `classes` must be either an array of class names or a hash whose keys are class names. That is, the following are equivalent:

```yaml
classes:
  - common
  - puppet
  - dns
  - ntp

classes:
  common:
  puppet:
  dns:
  ntp:
```

Parameterized classes cannot be used with the array syntax. When using the hash key syntax, the value for a parameterized class should be a hash of the class's parameters and values. Each value can be a string, number, array, or hash. String values should be quoted, since YAML parsers like to treat certain magical unquoted strings (like `on`) as booleans. Non-parameterized classes can have empty values.

```yaml
classes:
    common:
    puppet:
    ntp:
        ntpserver: 0.pool.ntp.org
    aptsetup:
        additional_apt_repos:
            - deb localrepo.example.com/ubuntu lucid production
            - deb localrepo.example.com/ubuntu lucid vendor
```

### Parameters

If present, the value of the `parameters` key must be a hash of valid variable names and associated values; these are exposed to the compiler as top scope variables. Each value can be a string, number, array, or hash.

```yaml
parameters:
    ntp_servers:
        - 0.pool.ntp.org
        - ntp.example.com
    mail_server: mail.example.com
    iburst: true
```


### Environment

If present, the value of `environment` must be a string representing the desired [environment][] for this node. This is the only environment used by the node in its requests for catalogs and files. If the key is absent, the node stays in the environment its agent requested.

```yaml
environment: production
```

### Complete example

```yaml
---
classes:
    common:
    puppet:
    ntp:
        ntpserver: 0.pool.ntp.org
    aptsetup:
        additional_apt_repos:
            - deb localrepo.example.com/ubuntu lucid production
            - deb localrepo.example.com/ubuntu lucid vendor
parameters:
    ntp_servers:
        - 0.pool.ntp.org
        - ntp.example.com
    mail_server: mail.example.com
    iburst: true
environment: production
```

## Example: a file-backed ENC

This ENC classifies nodes from one YAML file on the server. It runs on the Ruby that the `openvox-agent` package installs, which every OpenVox Server host has.

1. Save this script as `/usr/local/bin/openvox-enc` and make it executable:

   ```ruby
   #!/opt/puppetlabs/puppet/bin/ruby
   # frozen_string_literal: true

   # Classifies a node from the first matching entry in a YAML file.
   # Usage: openvox-enc <certname>

   require 'yaml'

   data_file = ENV.fetch('ENC_DATA', '/etc/puppetlabs/puppet/enc.yaml')

   begin
     certname = ARGV.fetch(0) { raise ArgumentError, 'usage: openvox-enc <certname>' }

     nodes = YAML.safe_load_file(data_file)
     raise "#{data_file}: expected a mapping of certname patterns to classifications" unless nodes.is_a?(Hash)

     _pattern, node = nodes.find { |pattern, _| File.fnmatch?(pattern.to_s, certname) }
     puts YAML.dump(node || { 'classes' => [] })
   rescue StandardError => e
     # A failed ENC's stdout reaches the server log and the agent. Its stderr doesn't.
     puts "openvox-enc: #{e.message}"
     exit 1
   end
   ```

   ```console
   sudo chmod 0755 /usr/local/bin/openvox-enc
   ```

2. Create `/etc/puppetlabs/puppet/enc.yaml`. Each key is a certname or a shell glob, and each value follows the [ENC output format](#enc-output-format). The script returns the first entry that matches, so list a certname before any glob that also matches it. Quote a key that starts with `*`. Every environment you name here must exist on the server; the example uses `staging`.

   ```yaml
   ---
   time01.example.com:
     classes:
       - role::timeserver

   web*.example.com:
     classes:
       - role::webserver
     environment: staging

   '*':
     classes:
       - role::base
   ```

   Keep the file outside your environments, because the ENC is what assigns a node to one. Without the final `'*'` entry, a node that matches nothing gets no classes from this ENC.

3. Run the script as the `puppet` user, which is how OpenVox Server runs it:

   ```console
   sudo -u puppet /usr/local/bin/openvox-enc web02.example.com
   ```

   ```yaml
   ---
   classes:
   - role::webserver
   environment: staging
   ```

   To test another data file, set the `ENC_DATA` environment variable to its path.

4. Set `external_nodes` to `/usr/local/bin/openvox-enc` as described in [Connecting an ENC](#connecting-an-enc), then restart the `puppetserver` service.

The script reads the data file on every compile, so an edit applies at the next agent run.

If the file is missing or isn't valid YAML, every compile fails, and the server log and the agent's error give the reason. Agents apply their cached catalog until you fix the file, unless [`usecacheonfailure`](configuration.html#usecacheonfailure) is off, as it is for `puppet agent --test`.
