---
layout: default
title: "OpenVox system requirements"
---

<!-- markdownlint-disable MD013 -->

OpenVox's system requirements can depend on your deployment type and size. Before installing, ensure your hardware and operating systems are compatible with the `openvox-agent` packages we publish.

> To install OpenVox, first [view the pre-install tasks](./install_pre.html).

## Hardware

The OpenVox agent service has no particular hardware requirements and can run on nearly anything.

However, the OpenVox server service is fairly resource intensive, and should be installed on a robust dedicated server.

* At a minimum, your OpenVox server should have two processor cores and 4 GB of RAM. The packages set a 2 GB JVM heap, and the server needs more memory on top of that. On a smaller host, reduce the heap.
* To comfortably serve about 1,000 nodes, it should have 2-4 processor cores and 8 GB of RAM, with the heap raised to 4 GB.

To change the heap, or to size a larger server, see the [OpenVox Server tuning guide](/openvox-server/9.x/tuning_guide.html).

The demands on the OpenVox server vary widely between deployments. The total needs are affected by the number of agents being served, how frequently those agents check in, how many resources are being managed on each agent, and the complexity of the manifests and modules in use.

## Agent and server version compatibility

Find your agent version in the first column and read across to your server version.

| Agent | OpenVox Server 8 | OpenVox Server 9 |
| ----- | ---------------- | ---------------- |
| 7 (OpenVox or Puppet) | Supported | Supported |
| 8 (OpenVox or Puppet) | Supported | Supported |
| OpenVox 9 | Not supported | Supported |

Agents older than version 7 may still work, but they are not tested or supported. An agent of a newer major version than its server is not supported, so upgrade servers before agents, as described in [Upgrading from OpenVox 8 to OpenVox 9](upgrade_major.html#test-then-upgrade).

## OpenVox agent and operating system support life cycles

OpenVox aims to build packages for an operating system for as long as its vendor supports it. When a platform is dropped from the build list, its existing packages stay on the package servers; the [Supported platforms](supported_platforms.html) page lists those platforms and the last version built for each. If you need new builds for a platform that is no longer built, a commercial support partner may be able to help; see the [support page](https://voxpupuli.org/openvox/support/).

## Platforms with packages

The operating systems with official `openvox-agent`, `openvox-server`, and `openvoxdb` packages are listed on the [Supported platforms](supported_platforms.html) page. That page is generated from the build system's platform list and the package servers, and it also lists the platforms whose packages remain available but are no longer built.

## Platforms without packages

OpenVox and its prerequisites are known to run on the following platforms, but we do not provide official open source packages or perform automated testing.

* Other Linux:
  * Gentoo Linux
  * Mandriva Corporate Server 4
  * Arch Linux

* Other Unix:
  * Oracle Solaris, version 10 and higher
  * AIX, version 6.1 and higher
  * FreeBSD 4.7 and later
  * OpenBSD 4.1 and later
  * HP-UX

## Prerequisites

If you install OpenVox via the official packages, you don't need to worry about prerequisites; your system's package manager handles all of them. These are only listed for those running Puppet from source or on unsupported systems.

* **Ruby:** OpenVox 9 packages bundle and test with Ruby 4.0.x, so you should use this version. The `openvox` gem requires at least Ruby 3.2. Other interpreters and versions of Ruby are not covered by our tests.

* Mandatory libraries:

  * CFPropertyList 2.2 or later
  * [Hiera](/openvox/latest/hiera_intro.html) 3.2.1 or later
  * [Facter](/openfact/latest/) 2.0 or later

* Optional libraries: The `msgpack` gem is required if you are using [msgpack serialization](subsystem_msgpack.html).
