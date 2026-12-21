---
layout: default
title: "OpenVox Server: Tuning Guide"
canonical: "/puppetserver/latest/tuning_guide.html"
---

Three settings decide how much work one OpenVox Server can do: the number of JRuby instances, the JVM heap size, and the JVM code cache size. Size them together.

## How OpenVox Server uses JRuby

OpenVox Server runs Puppet's Ruby code in a pool of JRuby instances. The Ruby code is not thread-safe, so each instance handles one request at a time. When every instance is busy, new requests wait until one is free.

## Sizing a server

| Setting | Starting point |
| --- | --- |
| JRuby instances | At most the number of CPU cores |
| Heap | 512 MB, plus 512 MB for each JRuby instance |
| Code cache | `512m` for fewer than 6 instances, `1g` for 6 to 12, `2g` for more than 12 |

Set the number of JRuby instances with `max-active-instances` in the `jruby-puppet` section of [`puppetserver.conf`](./config_file_puppetserver.html). Set the heap with `-Xms` and `-Xmx`, and the code cache with `-XX:ReservedCodeCacheSize`, in `JAVA_ARGS` in the defaults file.

The defaults file is `/etc/sysconfig/puppetserver` on Red Hat family systems and `/etc/default/puppetserver` on Debian and Ubuntu. [Restart the service](./restarting.html) after you change these settings.

### Number of JRuby instances

`max-active-instances` is the number of requests the server can run Ruby code for at the same time. If you don't set it, the server uses one fewer than the number of CPU cores, with a maximum of 4. That maximum is too low for a large host, so set the value yourself.

Setting it higher than the number of CPU cores doesn't let the server do more work, unless requests spend time waiting on the network, for example in a report processor.

### JVM heap size

Each JRuby instance loads its own copy of Puppet's Ruby code and your modules, and needs working memory to compile catalogs. Allow more than 512 MB for each instance if you have many modules or a lot of Hiera data. Set `-Xms` and `-Xmx` to the same value. The packages ship with a 2 GB heap.

The host needs more memory than the heap. The code cache and other JVM memory come on top of it, and the service doesn't start unless the host has at least 1.1 times the heap size in RAM.

### Code cache size

The JVM keeps compiled code in a code cache, which is separate from the heap. Every JRuby instance adds to it.

The JVM doesn't start with a code cache above `2g`, so the code cache also limits how many JRuby instances one server can run.

If you limit metaspace with `-XX:MaxMetaspaceSize`, that limit might need to grow with the number of JRuby instances as well.

### Example

A host with 8 CPU cores and 16 GB of memory can run seven JRuby instances, which need a 4 GB heap and a 1 GB code cache.

In the `jruby-puppet` section of `puppetserver.conf`:

```hocon
max-active-instances: 7
```

In the defaults file, keeping any other arguments that are already there:

```sh
JAVA_ARGS="-Xms4g -Xmx4g -XX:ReservedCodeCacheSize=1g -Djruby.logger.class=com.puppetlabs.jruby_utils.jruby.Slf4jLogger"
```

### Other settings

[`multithreaded`](./config_file_puppetserver.html) mode serves all requests from one JRuby instance, which uses less memory. It is experimental and not recommended for production, because OpenVox and many modules aren't thread-safe. [`compile-mode`](./config_file_puppetserver.html) controls whether JRuby compiles Ruby code.

`environment_timeout` in `puppet.conf` defaults to `0`, which disables environment caching. For better performance, set it to `unlimited` and [flush the environment cache](./admin-api/v1/environment-cache.html) each time you deploy code. See [`environment_timeout`](/openvox/8.x/environments_creating.html#environment_timeout).

## Tuning advice

The sizes above are starting points. The right values depend on your Puppet code, your catalogs, and how often agents check in, so adjust them to what you see on your own servers.

What helps:

- **Measure before you change anything.** If [requests aren't waiting for a JRuby instance](puppet_server_metrics_performance.html#request-handling-capacity), more instances won't help.
- **Change one setting at a time.** Compare the server before and after at the same time of day, when the load is similar.
- **Raise `max-active-instances` when you add CPUs to a virtual machine.** The default stops at 4 instances, so a larger machine does no more work until you change it.
- **Let the server warm up before you judge a change.** After a restart, each instance compiles slowly at first. In a load test, a server with 15 instances under full load took 15 to 20 minutes to reach full speed. For the same reason, restart compilers one at a time.
- **Cache environments before you add hardware.** Setting [`environment_timeout`](#other-settings) to `unlimited` raised throughput in the same test.
- **Spread out agent runs.** Agents that start together keep checking in together, for example after their service restarts on many nodes at once, or when cron runs them at the same minute. [Count the catalog requests per minute](#requests-wait-for-a-jruby-instance) to see whether this happens on your server.
  Give each node its own cron minute with [`fqdn_rand`](/openvox/8.x/function.html#fqdn_rand), or use the [`splay` setting](/openvox/8.x/services_agent_unix.html#run-openvox-agent-as-a-cron-job). If you don't need a run every 30 minutes, a longer `runinterval` also reduces the load.

What to avoid:

- **Adding instances to speed up slow catalogs.** More instances compile more catalogs at once, but each catalog takes just as long. Look for the cause in your Puppet code, Hiera data, or OpenVoxDB.
- **Sizing for the whole host when it runs other services.** If OpenVoxDB or PostgreSQL runs on the same host, leave CPU and memory for them.
- **Overcommitting the virtualization host.** OpenVox Server slows down when it has to wait for CPU time or when its memory is swapped out. Reserve memory for the virtual machine.
- **Copying another site's numbers.** A limit that suits one site's code and hardware can be wrong for yours. Find out the reason for a number before you use it.

## When a server reaches its limits

### Requests wait for a JRuby instance

Every instance is busy. [Applying metrics to improve performance](./puppet_server_metrics_performance.html) shows how to tell whether the server needs more JRuby instances or more compilers.

Agents that check in at the same time can also cause this. Count the catalog requests per minute in the access log:

```console
sudo awk '/\/puppet\/v3\/catalog\// {print substr($4, 2, 17)}' /var/log/puppetlabs/puppetserver/puppetserver-access.log | uniq -c
```

If the counts jump at regular intervals, [spread out the agent runs](#tuning-advice) before you add instances or compilers.

By default the queue has no limit, and a request waits up to 20 minutes for an instance (`borrow-timeout`). To turn requests away when the queue is long, set [`max-queued-requests`](./config_file_puppetserver.html). Once that many requests are waiting, the server answers new agent requests with a 503 response and a `Retry-After` header, and the agents retry after the delay.
Puppet recommends starting with 12 waiting requests for each JRuby instance, up to 150. For 4 instances, that is `48`.

### The heap fills up

Garbage collection uses more CPU as the heap fills. If the JVM can't free enough memory, it reports an `OutOfMemoryError` and exits. Increase the heap, or reduce `max-active-instances`.

To find out what used the memory, add these arguments to `JAVA_ARGS`:

```text
-XX:+HeapDumpOnOutOfMemoryError
-XX:HeapDumpPath=/var/log/puppetlabs/puppetserver
```

The JVM then writes an `.hprof` file to that directory, which you can load into a profiler. The path is needed because the service runs in a directory it can't write to. The file can be larger than the heap.

### The code cache fills up

The JVM stops compiling code, and catalog compilation slows down. The JVM logs a warning that ends in `is full. Compiler has been disabled.`, which you can find in the output of `journalctl -u puppetserver`.

To see how full the code cache is, run `jcmd` as the `puppet` user with the service's process ID:

```console
sudo -u puppet jcmd <PID> Compiler.codecache
```

On Red Hat family systems, `jcmd` comes with the Java package the server already uses. On Debian and Ubuntu, install the matching `openjdk-<VERSION>-jdk-headless` package.

If a `2g` code cache still fills up, reduce `max-active-instances` and [add compilers](./scaling_puppet_server.html).
