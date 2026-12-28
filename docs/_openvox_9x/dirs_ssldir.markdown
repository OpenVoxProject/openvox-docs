---
layout: default
title: "Directories: SSLdir"
---


[ssldir]: ./configuration.html#ssldir
[cadir]: ./configuration.html#cadir
[cacrl]: ./configuration.html#cacrl
[cacert]: ./configuration.html#cacert
[cakey]: ./configuration.html#cakey
[capub]: ./configuration.html#capub
[cert_inventory]: ./configuration.html#cert_inventory
[csrdir]: ./configuration.html#csrdir
[serial]: ./configuration.html#serial
[signeddir]: ./configuration.html#signeddir
[requestdir]: ./configuration.html#requestdir
[hostcsr]: ./configuration.html#hostcsr
[certdir]: ./configuration.html#certdir
[hostcert]: ./configuration.html#hostcert
[localcacert]: ./configuration.html#localcacert
[hostcrl]: ./configuration.html#hostcrl
[privatedir]: ./configuration.html#privatedir
[passfile]: ./configuration.html#passfile
[privatekeydir]: ./configuration.html#privatekeydir
[hostprivkey]: ./configuration.html#hostprivkey
[publickeydir]: ./configuration.html#publickeydir
[hostpubkey]: ./configuration.html#hostpubkey
[vardir]: ./dirs_vardir.html
[confdir]: ./dirs_confdir.html
[certname]: ./configuration.html#certname


OpenVox stores a node's certificates and keys in the `ssldir` directory. This directory has the same structure on agent nodes and on hosts that run OpenVox Server. The certificate authority (CA) keeps its own files in a separate directory, the [CA directory](#the-ca-directory).

## Location of the `ssldir` directory

By default, the `ssldir` directory is located at `$confdir/ssl`. For more information about the `confdir` folder, see [confdir][confdir].

Its location can be configured with the [`ssldir` setting][ssldir]. To see what the location is on one of your nodes, run `puppet config print ssldir`.

> **Note:** Some third-party Puppet packages for Linux put the ssldir in the [vardir][] instead of the [confdir][]. The right place for it in the filesystem hierarchy is debatable; the contents are automatically generated and will tend to grow, but are also important, relatively difficult to replace, and can be considered configuration.
>
> If a distro changes the `ssldir` directory location, it will do so by setting `ssldir` in the `$confdir/puppet.conf` file, usually in the `[main]` section. You can find out its location by running `puppet config print ssldir`.

## What the `ssldir` directory contains

The `ssldir` directory contains certificates, private keys, certificate signing requests (CSRs), and other cryptographic documents.

The `ssldir` directory on agent nodes and OpenVox Server hosts contains a private key (`private_keys/<certname>.pem`), a signed certificate (`certs/<certname>.pem`), a copy of the CA certificate (`certs/ca.pem`), and a copy of the certificate revocation list (CRL) (`crl.pem`).
If these files don't exist, they are either generated locally or requested from the CA.

While a node waits for the CA to sign its certificate, its CSR is in `certificate_requests/<certname>.pem`. The agent deletes the CSR after it downloads the certificate.

Since agent and server credentials are identified by [certname][], an OpenVox agent process and OpenVox Server process running on the same host can use the same credentials.

## The `ssldir` directory structure

All of the files and directories in the `ssldir` directory have corresponding settings, which can be used to individually change their locations. However, this is generally not recommended.

The permissions mode of the `ssldir` directory should be 0771, and it and every file it contains should be owned by the user that OpenVox runs as: root or Administrator on agent nodes, and `puppet` on an OpenVox Server host. Ownership and permissions in the `ssldir` directory should be managed automatically.

The `ssldir` has the following structure:

* `ca` _(symbolic link)_ --- On the CA server only, a link to the [CA directory](#the-ca-directory), kept for backward compatibility.
* `certificate_requests` _(directory)_ --- Contains the CSR this node generated, until the node downloads its signed certificate. Mode: 0755. Setting: [`requestdir`][requestdir].
  * `<certname>.pem` --- This node's CSR. Mode: 0644. Setting: [`hostcsr`][hostcsr].
* `certs` _(directory)_ --- Contains any signed certificates present on this node. This includes the node's own certificate, as well as a copy of the CA certificate (for use when validating certificates presented by other nodes). Mode: 0755. Setting: [`certdir`][certdir].
  * `<certname>.pem` --- This node's certificate. Mode: 0644. Setting: [`hostcert`][hostcert].
  * `ca.pem` --- A local copy of the CA certificate. Mode: 0644. Setting: [`localcacert`][localcacert].
* `crl.pem` --- A copy of the certificate revocation list (CRL) retrieved from the CA, for use by OpenVox agent or OpenVox Server. Mode: 0644. Setting: [`hostcrl`][hostcrl]. On a host that runs OpenVox Server with the CA service,
  the server overwrites this file with the CA's CRL. See [how OpenVox Server uses `hostcrl`](/openvox-server/latest/puppet_conf_setting_diffs.html#hostcrl).
* `private` _(directory)_ --- Usually does not contain any files. Mode: 0750. Setting: [`privatedir`][privatedir].
  * `password` --- The password to a node's private key. Usually not present. The conditions in which this file would exist are not defined. Mode: 0640. Setting: [`passfile`][passfile].
* `private_keys` _(directory)_ --- Contains any private keys present on this node. This should generally
    only include the node's own private key, although on the CA it might also contain any private keys
    created by the `puppetserver ca generate` command. It will never contain the private key for the CA
    certificate. Mode: 0750. Setting: [`privatekeydir`][privatekeydir].
  * `<certname>.pem` --- This node's private key. Mode: 0640. Setting: [`hostprivkey`][hostprivkey].
* `public_keys` _(directory)_ --- Contains public keys written by OpenVox Server and the `puppetserver ca` command. The agent does not save its public key. Mode: 0755. Setting: [`publickeydir`][publickeydir].
  * `<certname>.pem` --- This node's public key. Mode: 0644. Setting: [`hostpubkey`][hostpubkey].

## The CA directory

The CA's files are on the CA server only, in the directory named by the [`cadir` setting][cadir]. The default is `/etc/puppetlabs/puppetserver/ca`.

If `$ssldir/ca` exists and is a directory, which was the default location before Puppet 7, `cadir` defaults to that directory instead. To move it to the current location, stop OpenVox Server, run `puppetserver ca migrate`, and start the server again. The command refuses to run while the server is running.

The directory is owned by the `puppet` user and has mode 0750. It has the following structure:

* `ca_crl.pem` --- The CA's copy of the CRL, which it updates when a certificate is revoked. Setting: [`cacrl`][cacrl].
* `ca_crt.pem` --- The CA certificate. A CA created by `puppetserver ca setup` has two certificates in this file: the intermediate certificate that signs node certificates, then the root certificate. A CA that OpenVox Server creates on its first start has one self-signed certificate. Setting: [`cacert`][cacert].
* `ca_key.pem` --- The private key of the certificate that signs node certificates. One of the most security-critical files in the deployment. Setting: [`cakey`][cakey].
* `ca_pub.pem` --- The CA's public key. Setting: [`capub`][capub].
* `infra_crl.pem`, `infra_inventory.txt`, and `infra_serials` --- Used by the [infrastructure CRL](/openvox-server/latest/infrastructure_crl.html).
* `inventory.txt` --- A list of all certificates the CA has signed, along with their serial numbers and validity periods. Setting: [`cert_inventory`][cert_inventory].
* `requests` _(directory)_ --- Contains CSRs that were received but have not yet been signed. The CA deletes CSRs from this directory after signing them. Setting: [`csrdir`][csrdir].
  * `<name>.pem` --- Individual CSR files.
* `root_key.pem` --- The private key of the root certificate. Present only when `puppetserver ca setup` created the CA.
* `serial` --- A file containing the serial number for the next certificate the CA will sign. Setting: [`serial`][serial].
* `signed` _(directory)_ --- Contains copies of all certificates the CA has signed. Setting: [`signeddir`][signeddir].
  * `<name>.pem` --- Individual signed certificate files.
