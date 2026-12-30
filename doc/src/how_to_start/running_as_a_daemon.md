---
title: "Running ntopng as a Daemon"
description: "Ntopng can be run in daemon mode on Unix systems and optionally be run automatically on system startup. Daemon execution and status are controlled with..."
outline: [2, 3]
lastUpdated: 2025-04-24T12:47:34+02:00
---
# Running ntopng as a Daemon {#running-ntopng-as-a-daemon}

Ntopng can be run in daemon mode on Unix systems and optionally be run automatically on system startup. Daemon execution and status are controlled with systemd using the `systemctl` script.
The systemd script is installed automatically on Unix systems as it is part of any standard ntopng installation procedure.

## Daemon Configuration File {#daemon-configuration-file}

Ntopng configuration file is required when running it as a daemon. The configuration file has to be named `ntopng.conf` and must be placed under `/etc/ntopng/`. The interested reader can find an example in [The ntopng Configuration File](/how_to_start/configuration_file.md). A default configuration file is created when installing ntopng from any binary package.

## Automatic Daemon Startup on Boot {#automatic-daemon-startup-on-boot}

Automatic startup on boot is controlled by enabling or disabling the ntopng service:

```bash
systemctl enable ntopng
systemctl disable ntopng
```

## Daemon Control {#daemon-control}

On Unix systems the ntopng daemon can be controlled with systemd using the `systemctl` tool. All the standard options are accepted. The options and the usage of the daemon control script are discussed below.

### start {#start}

This option is used to start the ntopng daemon

```bash
systemctl start ntopng
```

### stop {#stop}

This option is used to stop an ntopng daemon instance. For example

```bash
systemctl stop ntopng
```

### restart {#restart}

This option causes the restart of the ntopng instance.

```bash
systemctl restart ntopng
```

### status {#status}

This option prints the status of the ntopng daemon.

```bash
systemctl status ntopng
```

## Running Multiple Daemons {#running-multiple-daemons}

Multiple ntopng daemons can be run on the same machine when
`systemd` is available. In general, this is not necessary as a
single ntopng is multi-tenant and can handle multiple
interfaces. However, there are circumstances under which it is
desirable to have multiple ntopng instances running.

To run multiple ntopng daemons, `systemctl` can be used. Each
daemon is identified by a `<name>` so that `systemctl` can
be used with this identifier when controlling the daemon. For example:

```bash
systemctl start ntopng@eno1
systemctl stop ntopng@eno1
systemctl start ntopng@lo
systemctl stop ntopng@lo
```

Each daemon must have its own configuration file under
`/etc/ntopng` and the configuration file name must be named as
`ntopng-<name>.conf`. The example above assumes two files
`ntopng-eno1.conf` and `ntopng-lo.conf` exist under
`/etc/ntopng`.

In order to run multiple daemons on the same machine, each daemon
must be guaranteed to have its own Redis database (option `-r`), its
own HTTP/HTTPS ports (options `-w` and `-W`), and its own
data directory (option `-d`). Those options must be specified in
each daemon's configuration file.

In order to start daemons on boot, it is necessary to enable them as

```bash
systemctl enable ntopng@eno1
systemctl enable ntopng@lo
```

Daemons which have been enabled will be automatically
restarted after each ntopng update. Note that backup and restore of
ntopng configuration is not supported when multiple daemons are in use.

## Accessing ntopng behind a Reverse Proxy {#accessing-ntopng-behind-a-reverse-proxy}

If you have many ntopng instances that you want to mask behind a proxy the
`-Z` option is what you look for. See the man page for more information.

## Using ntopng with a HTTP(S) Proxy {#using-ntopng-with-a-http-s-proxy}

If ntopng is behind a proxy which is used to access the Internet, proxy information
should be configured into standard environment variables to let ntopng detect them
and connect to the internet (e.g. for downloading blacklists, or for reaching the
[LLM providers](/nanalyst/llm_setup.md) used by nAnalyst). Both HTTP and HTTPS
are supported.

```bash
export http_proxy=http://127.0.0.1:3128
export https_proxy=http://127.0.0.1:3128
export no_proxy=localhost,127.0.0.1
ntopng -i eth0
```

The proxy is used for all the HTTP(S) requests made by ntopng. List in `no_proxy`
the servers that ntopng must contact directly, separated by commas: for example a
local InfluxDB, a local LLM or an internal webhook.

### Proxy with the systemd service {#proxy-with-the-systemd-service}

::: warning
When ntopng runs as a service, the variables set in `/etc/environment` or in a shell
profile are **not** used: they are only read by login sessions. This is why `curl` can work
from a shell of the same machine while ntopng does not use the proxy.
:::

Add the variables to the ntopng service with:

```bash
sudo systemctl edit ntopng
```

This opens a file with the local settings of the service, which is not modified by the ntopng updates. Add:

```text
[Service]
Environment="http_proxy=http://127.0.0.1:3128"
Environment="https_proxy=http://127.0.0.1:3128"
Environment="no_proxy=localhost,127.0.0.1"
```

If the proxy URL contains a `%` character (e.g. in an encoded password), write it as `%%`.

Then restart ntopng:

```bash
sudo systemctl restart ntopng
```

When [multiple daemons](#running-multiple-daemons) are used, replace `ntopng` with `ntopng@<name>`
in the commands above.

To check that the running ntopng has the variables:

```bash
sudo cat /proc/$(pidof ntopng)/environ | tr '\0' '\n' | grep -i proxy
```

Alternatively, the variables can be set for all the services of the machine, in
`/etc/systemd/system.conf`:

```text
[Manager]
DefaultEnvironment="http_proxy=http://127.0.0.1:3128"
DefaultEnvironment="https_proxy=http://127.0.0.1:3128"
DefaultEnvironment="no_proxy=localhost,127.0.0.1"
```

Then apply the change and restart ntopng:

```bash
sudo systemctl daemon-reexec
sudo systemctl restart ntopng
```
