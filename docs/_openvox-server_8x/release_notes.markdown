---
layout: default
title: "OpenVox Server: Release Notes"
canonical: "/openvox-server/latest/release_notes.html"
---

{% include alert.html type="note" title="Maintenance" content="OpenVox Server 8 is in maintenance and receives high-priority and security fixes only. [OpenVox Server 9](/openvox-server/9.x/release_notes.html) is the current major version. See the [release lifecycle](/openvox/latest/release_lifecycle.html)." %}

{% include release_notes.html product="OpenVox Server" %}

## OpenVox Server 8.17.1

Released October 29, 2026.

This is a security release of OpenVox Server.

All bug fixes, new features and other changes are provided on the [project's GitHub release page](https://github.com/OpenVoxProject/openvox-server/releases/tag/8.17.1).

Notable changes in this release:

- The `openvox-server` package now requires `openvox-agent` 8.31.2 or later, so upgrading the server also upgrades the agent on the same host.
- Jackson is updated to 2.21.8, which fixes [CVE-2026-110879](https://nvd.nist.gov/vuln/detail/CVE-2026-110879) in jackson-databind. Where polymorphic type handling uses class-name type ids, classes named as generic type arguments or array element types inside a type id were not checked by `PolymorphicTypeValidator`, so crafted input could instantiate arbitrary classes.
- Joni, the regular expression library used by JRuby, is updated from 2.2.5 to 2.2.8 ([#739](https://github.com/OpenVoxProject/openvox-server/pull/739)).
  It prevents a size overflow when compiling a regular expression, a bug similar to the Ruby regexp bugs behind CVE-2026-93577 and CVE-2026-97229 that [OpenVox 8.31.2](/openvox/8.x/release_notes.html#openvox-8312) patches in the agent. It also fixes an endless loop on invalid Unicode input.
- Bundled components are updated, including ASM 9.11.1, Jetty 12.1.14, Logback 1.6.6, Ring 1.15.6, commons-codec 1.23.0, jcodings 1.0.64, and trapperkeeper-webserver 12.1.2.

### Security Issues Resolved in 8.17.1

| Identifier                                                          | CVSS 3.1 Score | Resolved By                                                                  |
| :------------------------------------------------------------------ | :------------: | :--------------------------------------------------------------------------- |
| [CVE-2026-110879](https://nvd.nist.gov/vuln/detail/CVE-2026-110879) |       9.3      | `pkg:maven/com.fasterxml.jackson.core/jackson-databind@2.21.8`               |
| [CVE-2026-68495](https://nvd.nist.gov/vuln/detail/CVE-2026-68495)   |       8.7      | `pkg:maven/com.fasterxml.jackson.dataformat/jackson-dataformat-cbor@2.21.8`  |
| [CVE-2026-104895](https://nvd.nist.gov/vuln/detail/CVE-2026-104895) |       8.7      | `pkg:maven/com.fasterxml.jackson.dataformat/jackson-dataformat-smile@2.21.8` |
| [CVE-2026-68496](https://nvd.nist.gov/vuln/detail/CVE-2026-68496)   |       8.7      | `pkg:maven/com.fasterxml.jackson.dataformat/jackson-dataformat-smile@2.21.8` |
| [CVE-2026-76184](https://nvd.nist.gov/vuln/detail/CVE-2026-76184)   |       8.2      | `pkg:maven/org.eclipse.jetty/jetty-client@12.1.14`                           |
| [CVE-2026-77711](https://nvd.nist.gov/vuln/detail/CVE-2026-77711)   |       8.2      | `pkg:maven/org.eclipse.jetty/jetty-client@12.1.14`                           |
| [CVE-2026-19864](https://nvd.nist.gov/vuln/detail/CVE-2026-19864)   |       5.6      | `pkg:maven/org.eclipse.jetty/jetty-client@12.1.14`                           |
| [CVE-2026-19863](https://nvd.nist.gov/vuln/detail/CVE-2026-19863)   |       9.3      | `pkg:maven/org.eclipse.jetty/jetty-security@12.1.14`                         |
| [CVE-2026-110263](https://nvd.nist.gov/vuln/detail/CVE-2026-110263) |       6.8      | `pkg:maven/org.ow2.asm/asm@9.11.1`                                           |
| [CVE-2026-110257](https://nvd.nist.gov/vuln/detail/CVE-2026-110257) |       6.8      | `pkg:maven/org.ow2.asm/asm@9.11.1`                                           |
| [CVE-2026-110258](https://nvd.nist.gov/vuln/detail/CVE-2026-110258) |       6.8      | `pkg:maven/org.ow2.asm/asm@9.11.1`                                           |
| [CVE-2026-110260](https://nvd.nist.gov/vuln/detail/CVE-2026-110260) |       6.8      | `pkg:maven/org.ow2.asm/asm@9.11.1`                                           |
| [CVE-2026-110261](https://nvd.nist.gov/vuln/detail/CVE-2026-110261) |       6.8      | `pkg:maven/org.ow2.asm/asm@9.11.1`                                           |

## OpenVox Server 8.17.0

Released October 7, 2026.

This is an enhancement and security release of OpenVox Server.

All bug fixes, new features and other changes are provided on the [project's GitHub release page](https://github.com/OpenVoxProject/openvox-server/releases/tag/8.17.0).

Notable changes in this release:

- The default `auth.conf` allows a certificate carrying the `pp_cli_auth` extension, which the server stamps on its own certificate, to call `DELETE` on the [environment cache endpoint](admin-api/v1/environment-cache.html). A post-deploy hook on the primary can flush the environment cache after r10k or g10k deploys code without adding a rule by hand.
- Bundled components are updated, including Jackson 2.21.7, Jolokia 2.6.2, Logback 1.6.5, SLF4J 2.0.20, jruby-utils 5.5.1, and trapperkeeper-metrics 2.3.3.

### Security Issues Resolved in 8.17.0

| Identifier                                                        | CVSS 3.1 Score | Resolved By                                                    |
| :---------------------------------------------------------------- | :------------: | :------------------------------------------------------------- |
| [CVE-2026-89425](https://nvd.nist.gov/vuln/detail/CVE-2026-89425) |       7.5      | `pkg:maven/com.fasterxml.jackson.core/jackson-core@2.21.7`     |
| [CVE-2026-89407](https://nvd.nist.gov/vuln/detail/CVE-2026-89407) |       7.5      | `pkg:maven/com.fasterxml.jackson.core/jackson-core@2.21.7`     |
| [CVE-2026-91777](https://nvd.nist.gov/vuln/detail/CVE-2026-91777) |       7.5      | `pkg:maven/com.fasterxml.jackson.core/jackson-databind@2.21.7` |
| [CVE-2026-91776](https://nvd.nist.gov/vuln/detail/CVE-2026-91776) |       7.5      | `pkg:maven/com.fasterxml.jackson.core/jackson-databind@2.21.7` |

## OpenVox Server 8.16.0

Released September 8, 2026.

This is an enhancement and bug-fix release of OpenVox Server.

All bug fixes, new features and other changes are provided on the [project's GitHub release page](https://github.com/OpenVoxProject/openvox-server/releases/tag/8.16.0).

Notable changes in this release:

- The `openvox-server` package now requires `openvox-agent` 8.29.0 or later, so upgrading the server also upgrades the agent on the same host.
- The service-readiness notification to Trapperkeeper introduced in 8.15.0 is reverted.
- Bundled components are updated, including Jetty 12.1.12, Jolokia 2.6.1, Logback 1.6.3, and Trapperkeeper 5.0.6.

## OpenVox Server 8.15.2

Released July 27, 2026.

This is a bug-fix release of OpenVox Server.

All bug fixes, new features and other changes are provided on the [project's GitHub release page](https://github.com/OpenVoxProject/openvox-server/releases/tag/8.15.2).

## OpenVox Server 8.15.1

Released July 22, 2026.

This is a bug-fix release of OpenVox Server.

All bug fixes, new features and other changes are provided on the [project's GitHub release page](https://github.com/OpenVoxProject/openvox-server/releases/tag/8.15.1).

### Known Issues in 8.15.1

#### Carried over from previous release

The issue with `resolv` timeouts when using multiple IPv6 nameservers is also present
in this release.

{% include alert.html type="note" title="Fixed" content="This issue is fixed in 8.15.2." %}

## OpenVox Server 8.15.0

{% include alert.html type="note" title="Unreleased" content="Packages for version 8.15.0 were not released due to broken FIPS builds." %}

This is an enhancement, bug-fix, and security release of OpenVox Server.

All bug fixes, new features and other changes are provided on the [project's GitHub release page](https://github.com/OpenVoxProject/openvox-server/releases/tag/8.15.0).

### Security Issues Resolved in 8.15.0

| Identifier                                                        | CVSS 3.1 Score | Resolved By                                                    |
| :---------------------------------------------------------------- | :------------: | :------------------------------------------------------------- |
| [CVE-2026-29062](https://nvd.nist.gov/vuln/detail/CVE-2026-29062) |       7.5      | `pkg:maven/com.fasterxml.jackson.core/jackson-core@2.21.5`     |
| [CVE-2026-54513](https://nvd.nist.gov/vuln/detail/CVE-2026-54513) |       8.1      | `pkg:maven/com.fasterxml.jackson.core/jackson-databind@2.21.5` |
| [CVE-2026-54512](https://nvd.nist.gov/vuln/detail/CVE-2026-54512) |       8.1      | `pkg:maven/com.fasterxml.jackson.core/jackson-databind@2.21.5` |
| [CVE-2026-59889](https://nvd.nist.gov/vuln/detail/CVE-2026-59889) |       6.5      | `pkg:maven/com.fasterxml.jackson.core/jackson-databind@2.21.5` |
| [CVE-2026-59888](https://nvd.nist.gov/vuln/detail/CVE-2026-59888) |       6.5      | `pkg:maven/com.fasterxml.jackson.core/jackson-databind@2.21.5` |
| [CVE-2026-54518](https://nvd.nist.gov/vuln/detail/CVE-2026-54518) |       6.5      | `pkg:maven/com.fasterxml.jackson.core/jackson-databind@2.21.5` |
| [CVE-2026-54516](https://nvd.nist.gov/vuln/detail/CVE-2026-54516) |       5.3      | `pkg:maven/com.fasterxml.jackson.core/jackson-databind@2.21.5` |
| [CVE-2026-54517](https://nvd.nist.gov/vuln/detail/CVE-2026-54517) |       5.3      | `pkg:maven/com.fasterxml.jackson.core/jackson-databind@2.21.5` |
| [CVE-2026-54514](https://nvd.nist.gov/vuln/detail/CVE-2026-54514) |       5.3      | `pkg:maven/com.fasterxml.jackson.core/jackson-databind@2.21.5` |

### Known Issues in 8.15.0

#### `resolv` times out when `/etc/resolv.conf` contains multiple IPv6 nameservers

The JRuby 9.4.15.0 upgrade included in this release updated the Ruby `resolv`
library to a newer version. This newer `resolv` version introduced a mismatch
where queries to IPv6 DNS servers are sent using compressed addresses (e.g.
`2001:db8::1`), while responses arrive from un-compressed addresses (e.g.
`2001:db8:0:0:0:0:0:1`). This mis-match means that queries to IPv6 servers
are never seen as "answered" and the library returns an empty `[]` response
after waiting for 160 seconds.

This issue only occurs when `/etc/resolv.conf` is configured exclusively with
two or more IPv6 nameservers. For example:

```console
# cat /etc/resolv.conf
# Google Public DNS (IPv6)
nameserver 2001:4860:4860::8888
nameserver 2001:4860:4860::8844
```

This issue will affect modules that use the `Resolv` library to look up
DNS records, notably: `puppet-dnsquery`.

The following command can be used to test if an OpenVox Server is affected
by the issue:

```bash
/opt/puppetlabs/bin/puppetserver ruby -rtimeout -rresolv -e 'Timeout.timeout(10) { puts Resolv::DNS.new.getaddresses("voxpupuli.org") }'
```

The command will take several seconds to run, as a JVM is launched, but should
print a list of DNS addresses to STDOUT:

```console
104.21.84.238
172.67.198.227
2606:4700:3035::ac43:c6e3
2606:4700:3035::6815:54ee
```

The command will print a `Timeout::Error` if the issue is present:

```bash
Timeout::Error: execution expired
  timeout at uri:classloader:/META-INF/jruby.home/lib/ruby/stdlib/timeout.rb:199
   <main> at -e:1
```

{% include alert.html type="note" title="Fixed" content="This issue is fixed in 8.15.2." %}

## OpenVox Server 8.14.1

Released June 24, 2026.

This is a bug-fix release of OpenVox Server.

All bug fixes, new features and other changes are provided on the [project's GitHub release page](https://github.com/OpenVoxProject/openvox-server/releases/tag/8.14.1).

## OpenVox Server 8.14.0

{% include alert.html type="note" title="Unreleased" content="Packages for version 8.14.0 were not released due to broken APIs for monitoring service status and performance." %}

This is an enhancement, bug-fix, and security release of OpenVox Server.

All bug fixes, new features and other changes are provided on the [project's GitHub release page](https://github.com/OpenVoxProject/openvox-server/releases/tag/8.14.0).

### Security Issues Resolved in 8.14.0

| Identifier                                                        | CVSS 3.1 Score | Resolved By                                           |
| :---------------------------------------------------------------- | :------------: | :---------------------------------------------------- |
| [CVE-2026-2332](https://nvd.nist.gov/vuln/detail/CVE-2026-2332)   |       9.1      | `pkg:maven/org.eclipse.jetty/jetty-http@12.1.9`       |
| [CVE-2025-11143](https://nvd.nist.gov/vuln/detail/CVE-2025-11143) |       6.5      | `pkg:maven/org.eclipse.jetty/jetty-http@12.1.9`       |
| [CVE-2024-6763](https://nvd.nist.gov/vuln/detail/CVE-2024-6763)   |       5.3      | `pkg:maven/org.eclipse.jetty/jetty-http@12.1.9`       |
| [CVE-2026-54515](https://nvd.nist.gov/vuln/detail/CVE-2026-54515) |       5.3      | `pkg:maven/tools.jackson.core/jackson-databind@3.0.1` |
| [CVE-2026-1225](https://nvd.nist.gov/vuln/detail/CVE-2026-1225)   |       N/A      | `pkg:maven/ch.qos.logback/logback-core@1.5.32`        |

## OpenVox Server 8.13.0

Released May 4, 2026.

This is an enhancement and bug-fix release of OpenVox Server.

All bug fixes, new features and other changes are provided on the [project's GitHub release page](https://github.com/OpenVoxProject/openvox-server/releases/tag/8.13.0).

### Security Issues Resolved in 8.13.0

| Identifier                                                               | CVSS 3.1 Score | Resolved By                                                |
| :----------------------------------------------------------------------- | :------------: | :--------------------------------------------------------- |
| [GHSA-72hv-8253-57qq](https://github.com/advisories/GHSA-72hv-8253-57qq) |       N/A      | `pkg:maven/com.fasterxml.jackson.core/jackson-core@2.21.3` |

### Known Issues in 8.13.0

#### `jruby-openssl` 0.15.4 Fails to Parse EC Keys

The `openssl` JRuby library included in this release may fail to parse some PEM
files that previous versions were able to parse, resulting in errors such as:

```console
java.lang.NoSuchMethodError: 'org.bouncycastle.asn1.ASN1Primitive org.bouncycastle.asn1.sec.ECPrivateKey.getParameters()'
```

Not all files are affected, the error seems to be triggered by specific patterns in
ASN.1 content.

{% include alert.html type="note" title="Fixed" content="This issue is fixed in version 8.14.1." %}

## OpenVox Server 8.12.1

Released January 21, 2026.

This is a bug-fix release of OpenVox Server, addressing a performance regression introduced in 8.12.0.

All bug fixes, new features and other changes are provided on the [project's GitHub release page](https://github.com/OpenVoxProject/openvox-server/releases/tag/8.12.1).

## OpenVox Server 8.12.0

Released January 21, 2026.

This is a major release of OpenVox Server. Java 11 support has been removed; Java 17 or 21 is now
required. The build system has been significantly overhauled with new platform support (Amazon Linux 2,
Fedora 42/43, RHEL FIPS variants), migration to the `org.openvoxproject` namespace on Clojars, and
numerous security dependency updates addressing CVEs in JRuby, Jetty, Jackson, Logback, and Bouncy Castle.

All bug fixes, new features and other changes are provided on the [project's GitHub release page](https://github.com/OpenVoxProject/openvox-server/releases/tag/8.12.0).

## OpenVox Server 8.11.0

Released August 24, 2025.

This is a bug-fix and enhancement release of OpenVox Server.

All bug fixes, new features and other changes are provided on the [project's GitHub release page](https://github.com/OpenVoxProject/openvox-server/releases/tag/8.11.0).

## OpenVox Server 8.10.0

Released July 31, 2025.

This is an enhancement release of OpenVox Server, adding Java 21 support and security dependency updates.

All bug fixes, new features and other changes are provided on the [project's GitHub release page](https://github.com/OpenVoxProject/openvox-server/releases/tag/8.10.0).

## OpenVox Server 8.9.0

Released July 19, 2025.

This is the initial OpenVox Server release. It switches packaging to OpenVoxProject releases, replaces the `puppetserver-ca` gem with `openvoxserver-ca`, and removes the analytics/dropsonde integration.

All bug fixes, new features and other changes are provided on the [project's GitHub release page](https://github.com/OpenVoxProject/openvox-server/releases/tag/8.9.0).
