---
layout: default
title: "Install OpenVox Server"
---

[prereqs]: ./install_pre.html
[tuning]: ./tuning_guide.html
[install_linux]: /openvox/latest/install_linux.html
[openvoxdb]: /openvoxdb/latest/install_via_module.html
[intermediate_ca]: ./intermediate_ca.html
[compilers]: ./scaling_puppet_server.html#creating-and-configuring-compilers
[certname]: /openvox/latest/configuration.html#certname
[dns_alt_names]: /openvox/latest/configuration.html#dns_alt_names

Install `openvox-server` on the host that will act as the Puppet CA and catalog
compiler for your infrastructure.

**Before you begin:** Review the [pre-install tasks][prereqs] to confirm your
platform is supported, your Java version is correct, and port 8140 is open.

1. Enable the OpenVox repository for your distribution.

   On apt-based systems, download and install the release package for your OS from
   [apt.voxpupuli.org](https://apt.voxpupuli.org). For example, on Ubuntu 22.04:

   ```bash
   wget https://apt.voxpupuli.org/openvox8-release-ubuntu22.04.deb
   sudo dpkg -i openvox8-release-ubuntu22.04.deb
   sudo apt update
   ```

   On yum/dnf-based systems, install the release package for your OS from
   [yum.voxpupuli.org](https://yum.voxpupuli.org). For example, on EL 9:

   ```bash
   sudo rpm -Uvh https://yum.voxpupuli.org/openvox8-release-el-9.noarch.rpm
   ```

   For other distributions and versions, see the full list of release packages on
   the respective repository pages.

2. Install the package.

   On apt-based systems:

   ```bash
   sudo apt install openvox-server
   ```

   On yum/dnf-based systems:

   ```bash
   sudo yum install openvox-server
   ```

3. Create the certificate authority (CA).

   ```bash
   sudo /opt/puppetlabs/bin/puppetserver ca setup
   ```

   This creates a root certificate, an intermediate CA certificate, and the server's own certificate, valid for 15 years by default.
   A server that starts without a CA generates a single self-signed CA certificate instead, valid for 5 years by default.
   Setup gives the same [CA layout][intermediate_ca] as the OpenVox Server container image and the `theforeman/puppet` module.

   The server's certificate takes its names from [`certname`][certname] and [`dns_alt_names`][dns_alt_names] in `puppet.conf`, so set them first if the defaults don't suit.

   Skip this step on a [compiler][compilers]. If you have an external CA, run `puppetserver ca import` instead, as [Intermediate CA][intermediate_ca] describes.

4. Start and enable the service.

   ```bash
   sudo systemctl start puppetserver
   sudo systemctl enable puppetserver
   ```

5. Verify the installation.

   ```bash
   puppetserver --version
   sudo systemctl status puppetserver
   ```

   The service should be active and you should see a version string printed.

## What to do next

- [Install OpenVox agent on Linux][install_linux] — roll out agents to managed nodes.
- [Install OpenVoxDB][openvoxdb] (optional) — enables enhanced queries and reports about your infrastructure.
- Review the [tuning guide][tuning] if you need to adjust the default 2 GB JVM heap size.
