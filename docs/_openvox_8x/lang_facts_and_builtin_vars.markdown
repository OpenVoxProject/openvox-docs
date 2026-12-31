---
layout: default
title: "Language: Facts and built-in variables"
---

[definedtype]: ./lang_defined_types.html
[environment]: ./environments_about.html
[topscope]: ./lang_scope.html#top-scope
[core_facts]: /openfact/latest/core_facts.html
[facter]: /openfact/latest
[customfacts]: /openfact/latest/custom_facts.html
[external facts]: /openfact/latest/external_facts.html
[facterconfig]: /openfact/latest/configuring_openfact.html
[catalog]: ./lang_summary.html#compilation-and-catalogs
[noop]: ./configuration.html#noop
[environment_setting]: ./configuration.html#environment
[certname]: ./configuration.html#certname
[puppetdb_facts]: /openvoxdb/latest/api/overview.html
[scope]: ./lang_scope.html
[extensions]: ./ssl_attributes_extensions.html
[datatypes]: ./lang_data.html
[hashaccess]: ./lang_data_hash.html#accessing-values
[get]: ./function.html#get
[legacy_facts]: /openfact/latest/core_facts.html#legacy-facts
[include_legacy_facts]: ./configuration.html#include_legacy_facts
[upgrade_legacy]: /openvox/8.x/upgrade_major.html#legacy-facts-are-no-longer-sent

Before requesting a [catalog][] (or compiling one with `puppet apply`), Puppet will collect system information with [Facter][]. Puppet receives this information as **facts,** which are **pre-set variables** you can use anywhere in your manifests.

Puppet also pre-sets some **other special variables** which behave a lot like facts.

This page describes how to use facts and lists all of the special variables added by Puppet.

## Which facts?

Puppet can access the following facts:

* Facter's built-in [core facts][core_facts]
* Any [custom facts][customfacts] or [external facts][] present in your modules

You can see the [list of core facts][core_facts] to get acquainted with what's available. You can also run `facter -p` at the command line to see real-life values, or browse facts on node detail pages in the Puppet Enterprise console.

For building other tools, [PuppetDB's API][puppetdb_facts] offers powerful ways to to search and report on your entire deployment's facts. (PuppetDB is included in Puppet Enterprise.)

## Data types

This version of Puppet supports fact values of [any data type][datatypes]. It will never convert boolean, numeric, or structured facts to strings.

## Accessing facts from Puppet code

Read facts from the `$facts` hash, for example `$facts['kernel']`. Older code reads the same facts as top-scope variables, such as `$kernel` or `$::kernel`.

### The `$facts['fact_name']` hash

Facts are in the `$facts` hash, keyed by fact name. The variable name `$facts` is reserved, so local scopes cannot re-use it. To read a value inside a structured fact, use Puppet's normal [hash access syntax][hashaccess].

Example, with the `os.family` fact:

```puppet
if $facts['os']['family'] == 'RedHat' {
  # ...
}
```

The dotted names that `facter` prints, such as `os.family`, don't work on the hash directly, because `$facts.os.family` is parsed as a function call. Pass the dotted name to the [`get` function][get] instead: `$facts.get('os.family')`.

### Legacy and structured facts

A structured fact has a hash or array as its value, such as `os` or `networking`. A legacy fact is a flat name kept from older versions of Facter, such as `osfamily` or `ipaddress_eth0`. Most legacy facts repeat a value that is inside a structured fact, here `os.family` and `networking.interfaces.eth0.ip`. The [core facts reference][legacy_facts] lists them.

OpenFact still resolves legacy facts, but since OpenVox 8 they are left out of the facts used to compile a catalog unless [`include_legacy_facts`][include_legacy_facts] is `true`. Code that reads one no longer works: `$osfamily` and `$::osfamily` fail compilation with `Unknown variable`, and `$facts['osfamily']` is `undef` with no error. Use the structured fact instead.

[Legacy facts are no longer sent][upgrade_legacy] in the OpenVox 8 upgrade guide shows how to find and convert these references.

### Facts as top-scope variables

Every fact used for compilation is also a [top-scope variable][topscope], so `$kernel` and `$::kernel` usually have the same value as `$facts['kernel']`. Avoid this form in new code:

* Nothing about `$kernel` shows that it is a fact.
* It is not always the fact. A node classifier parameter with the same name replaces it, and inside a class a local `$kernel` hides it. Neither affects `$facts['kernel']`.
* puppet-lint warns about both `$kernel` and `$::kernel` by default.

### Improving performance by blocking or caching built-in facts

If Facter is taking a long time and slowing down your code, you can try configuring Facter to block or cache built-in facts. When a system has a lot of something --- for example, mount points or disks --- Facter can take a long time to collect the facts from each one. When this is a problem, you can speed up Facter’s collection by configuring these settings in `facter.conf`:

* `blocklist` for blocking built-in facts you’re uninterested in, or

* `ttls` for caching built-in facts you don’t need retrieved frequently.

For information about blocking built-in facts with `blocklist` and caching them with `ttls`, see [Configuring Facter with facter.conf][facterconfig].

## Special variables added by Puppet

In addition to Facter's core facts and any custom facts, Puppet creates some special variables of its own. The main categories of special variables are:

* **The `$trusted` hash,** which has trusted data from the node's certificate
* **Agent facts,** which are set by `puppet agent` or `puppet apply`
* **OpenVox Server variables,** which are set by the OpenVox Server (and sometimes by `puppet apply`)
* **Compiler variables,** which are special local variables set for each scope.

### Trusted facts

A few special **trusted facts** appear in a `$trusted` hash. They can be accessed in manifests as `$trusted['fact_name']`. The variable name `$trusted` is reserved, so local scopes cannot re-use it.

Normal facts are self-reported by the node, and nothing guarantees their accuracy. Trusted facts are extracted from the node's certificate, which can prove that the CA checked and approved them. This makes them useful for deciding whether a given node should receive sensitive data in its catalog.

The available keys in the `$trusted` hash are:

* `authenticated` --- an indication of whether the catalog request was authenticated, as well as how it was authenticated. The value will be one of:
  * `remote` for authenticated remote requests (as with agent/master Puppet configurations)
  * `local` for all local requests (as with standalone Puppet apply nodes)
  * `false` for unauthenticated remote requests (generally only possible if you've configured auth.conf to allow unauthenticated catalog requests)
* `certname` --- the node's subject CN, as listed in its certificate. (When first requesting its certificate, the node requests a subject CN matching the value of its `certname` setting.)
  * If `authenticated` is `remote`, this is the subject CN extracted from the node's certificate.
  * If `authenticated` is `local`, this is read directly from the `certname` setting.
  * If `authenticated` is `false`, the value of this key will be an empty string.
* `domain` --- the node's domain, as derived from its validated certificate name. The value can be empty if the certificate name doesn't contain a fully qualified domain name.
* `extensions` --- a hash containing any [custom extensions][extensions] present in the node's certificate.
  * The keys of the hash will be the [extension OIDs](./ssl_attributes_extensions.html#recommended-oids-for-extensions) --- any OIDs in the ppRegCertExt range will appear using their short names, and other OIDs will appear as plain dotted numbers.
  * If no extensions are present or `authenticated` is `local` or `false`, this will be an empty hash.
* `hostname` --- the node's hostname, as derived from its validated certificate name.

#### Examples

The `$trusted` hash generally looks something like this:

```puppet
{
  'authenticated' => 'remote',
  'certname'      => 'web01.example.com',
  'domain'        => 'example.com',
  'extensions'    => {
                      'pp_uuid'                 => 'ED803750-E3C7-44F5-BB08-41A04433FE2E',
                      'pp_image_name'           => 'storefront_production'
                      '1.3.6.1.4.1.34380.1.2.1' => 'ssl-termination'
                   },
  'hostname'      => 'web01'
}
```

Here's a snippet of example Puppet code using a [certificate extension][extensions]:

```puppet
if $trusted['extensions']['pp_image_name'] == 'storefront_production' {
  include private::storefront::private_keys
}
```

And an example [hiera.yaml file](./hiera_config_yaml_5.html) using certificate extensions in a hierarchy:

```yaml
---
version: 5
hierarchy:
  - name: "Certname"
    path: "nodes/%{trusted.certname}.yaml"
  - name: "Original VM image name"
    path: "images/%{trusted.extensions.pp_image_name}.yaml"
  - name: "Machine role (custom certificate extension)"
    path: "role/%{trusted.extensions.'1.3.6.1.4.1.34380.1.2.1'}.yaml"
  - name: "Common data"
    path: "common.yaml"
```

### `$server_facts` variable

The `$server_facts` variable provides a hash of server-side facts that cannot be overwritten by client side facts. This is important because it enables you to get trusted server facts that could otherwise be overwritten by client-side facts.

For example, the OpenVox Server sets the global `$::environment` variable to contain the name of the node's environment. However, if a node provides a fact with the name `environment`, that fact's value overrides the server-set `environment` fact.
The same happens with other server-set global variables, like `$::servername` and `$::serverip`. As a result, modules couldn't reliably use these variables for whatever their intended purpose was.

The `$server_facts` variable is opt-in. Its `trusted_server_facts` setting is set to false by default. If you set `trusted_server_facts` to `true`, the `$server_facts` variable will be populated, and will ensure that you get trusted server facts.

In addition, a warning will be issued any time a node parameter is overwritten.

#### Example

The following is an example `$server_facts` hash.

```puppet
{
  serverversion => "4.1.0",
  servername    => "v85ix8blah.delivery.puppetlabs.net",
  serverip      => "10.32.115.182",
  environment   => "production",
}
```

### OpenVox agent facts

OpenVox agent and Puppet apply both add several extra pieces of info to their facts before requesting or compiling a catalog. Like other facts, these are available as either top-scope variables or elements in the `$facts` hash.

* `$clientcert` --- the value of the node's [`certname` setting][certname]. (This is self-reported; for the verified certificate name, use `$trusted['certname']`.)
* `$clientversion` --- the current version of OpenVox agent.
* `$puppetversion` --- the current version of Puppet on the agent.
* `$clientnoop` --- the value of the node's [`noop` setting][noop] (true or false) at the time of the run.
* `$agent_specified_environment` --- the value of the node's [`environment` setting][environment_setting]. If the OpenVox Server's node classifier specified an environment for the node, `$agent_specified_environment` and `$environment` can have different values.

    If no value was set for the `environment` setting (in puppet.conf or with `--environment`), the value of `$agent_specified_environment` will be `undef`. (That is, it won't default to `production` like the setting does.)

### OpenVox Server variables

Several variables are set by the OpenVox Server. These are most useful when managing Puppet with Puppet. (For example, managing puppet.conf with a template.)

These are **not** available in the `$facts` hash.

* `$environment` (also available to `puppet apply`) --- the agent node's [environment][]. Note that nodes can accidentally or purposefully override this with a custom fact; the `$server_facts['environment']` variable always contains the correct environment, and can't be overridden.
* `$servername` --- the OpenVox Server's fully-qualified domain name. (Note that this information is gathered from the OpenVox Server by Facter, rather than read from the config files; even if the master's certname is set to something other than its fully-qualified domain name, this variable will still contain the server's fqdn.)
* `$serverip` --- the OpenVox Server's IP address.
* `$serverversion` --- the current version of Puppet on the OpenVox Server.
* `$settings::<name of setting>` (also available to `puppet apply`) --- the value of any of the master's [settings](./config_about_settings.html). This is implemented as a special namespace and these variables must be referred to by their qualified names.
  Note that, other than `$environment` and `$clientnoop`, the agent node's settings are **not** available in manifests. If you wish to expose them to the master in this version of Puppet, you will have to create a custom fact.
* `$settings::all_local` --- contains all variables in the `$settings` namespace as a Hash of `<SETTING-NAME> => <SETTING-VALUE>`. This helps you reference settings that might be missing, because a direct reference to such a missing setting raises an error when `--strict_variables` is enabled.

### Compiler variables

These variables are set in every [local scope][scope] by the compiler during compilation. They are mostly useful when implementing complex [defined types][definedtype].

These are **not** available in the `$facts` hash.

These variables are always defined (by the standards of the `strict_variables` setting), but their value is `undef` whenever no other value is applicable.

* `$module_name` --- the name of the module that contains the current class or defined type.
* `$caller_module_name` --- the name of the module in which the **specific instance** of the surrounding defined type was declared. This is only useful when creating versatile defined types which will be re-used by several modules.
