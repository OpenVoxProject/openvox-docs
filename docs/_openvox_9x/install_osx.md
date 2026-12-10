---
layout: default
title: "Installing OpenVox agent: macOS"
---

[agent_settings]: ./config_important_settings.html#settings-for-agents-all-nodes

These instructions cover installing `openvox-agent` on macOS systems.

Before installing `openvox-agent`, read the [pre-install tasks](./install_pre.html).

You can install the agent with Homebrew or with the macOS installer package.
Both methods install the same package, which bundles the runtime it needs, so
you do not need to install Ruby or other OpenVox dependencies separately.

## Install with Homebrew

The [OpenVox Homebrew tap](https://github.com/OpenVoxProject/homebrew-openvox)
publishes the agent as the `openvox9-agent` cask. You must have the
[Homebrew package manager](https://brew.sh/) installed. The `openvox9-agent`
cask requires macOS 13 Ventura or newer.

To install the agent:

```bash
brew install --cask openvoxproject/openvox/openvox9-agent
```

To upgrade the agent:

```bash
brew upgrade --cask openvox9-agent
```

OpenVox 8 is published as the `openvox8-agent` cask. The two casks conflict, so
Homebrew can't upgrade from one to the other and refuses to install
`openvox9-agent` while `openvox8-agent` is installed. To move from OpenVox 8 to
OpenVox 9, read [Upgrading from OpenVox 8 to OpenVox 9](./upgrade_major.html),
then uninstall the old cask and install the new one:

```bash
brew uninstall --cask openvox8-agent
brew install --cask openvoxproject/openvox/openvox9-agent
```

To uninstall the agent:

```bash
brew uninstall --cask openvox9-agent
```

Uninstalling the cask leaves `puppet.conf` and the node's certificates in
`/etc/puppetlabs/` in place.

## Install with the macOS installer (DMG)

1. Download the current macOS package from
   <https://downloads.voxpupuli.org/mac/openvox9/>.

2. Install the package with the graphical installer or from the command line.

### Graphical installation

1. Open the downloaded disk image.
2. Run the included installer package.
3. Follow the prompts to complete the installation.

### Command-line installation

1. Mount the disk image:

   ```bash
   sudo hdiutil mount <DMG FILE>
   ```

2. Install the package from the mounted image:

   ```bash
   sudo installer -pkg /Volumes/<IMAGE>/<PKG FILE> -target /
   ```

3. Unmount the disk image when you are done:

   ```bash
   sudo hdiutil unmount /Volumes/<IMAGE>
   ```

## After installation

1. Open a new terminal window to run `puppet` and `facter` without the full
   path. The package adds `/opt/puppetlabs/bin` to the `PATH` of terminals
   opened after the install.

2. Configure the server name in `puppet.conf` if your server is not reachable
   as `puppet`. For commonly changed settings, see the
   [agent settings list][agent_settings].

3. Run a test agent execution if this node will talk to an OpenVox Server:

   ```bash
   sudo /opt/puppetlabs/bin/puppet agent --test
   ```

4. Sign the certificate on the CA if your deployment uses manual certificate approval.

5. [Allow Full Disk Access](#allow-full-disk-access) so the agent can manage
   all resources on this Mac.

If you are replacing legacy Puppet packages on the machine, back up `/etc/puppetlabs/`
before you begin. OpenVox continues using the same configuration paths.

## Allow Full Disk Access

OpenVox needs Full Disk Access to manage macOS reliably. Without it, macOS
blocks some changes the agent makes, for example deleting users with the `user`
resource or editing crontabs with the `cron` resource. A blocked change fails
with an error like this:

```text
Error: Execution of '/usr/bin/dscl . -delete /Users/example' returned 40:
  <main> delete status: eDSPermissionError
<dscl_cmd> DS Error: -14120 (eDSPermissionError)
```

When the agent runs as a service or from cron, macOS does not ask for
permission, and the change fails. When you run the agent from a terminal,
macOS asks on behalf of the terminal app, and allowing it covers only that one
change.

To allow Full Disk Access, add the Ruby interpreter bundled with the agent:

1. Open **System Settings**, and go to **Privacy & Security** > **Full Disk Access**.
2. Click **+**, press **Command-Shift-G**, enter `/opt/puppetlabs/puppet/bin/ruby`,
   and click **Open**.
3. Make sure the switch next to **ruby** is on.

Add the Ruby interpreter, not the `puppet` command. The commands in
`/opt/puppetlabs/bin` are wrapper scripts, and macOS checks the Ruby process
they start. This gives Full Disk Access to everything that runs under the
bundled Ruby, including Facter, custom facts, and custom types and providers.

macOS has no command-line way to grant Full Disk Access. On a Mac without a
local display, such as a cloud instance, connect with Screen Sharing to follow
the steps above. To grant it across many Macs, use a Privacy Preferences Policy
Control (PPPC) configuration profile from your MDM server.
