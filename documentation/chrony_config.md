# chrony_config

The `chrony_config` resource manages the chrony package, service, and configuration file.

## Actions

| Action | Description |
| --- | --- |
| `:create` | Installs the chrony package, manages the configuration file, and enables and starts the service. Default action. |
| `:delete` | Stops and disables the service, removes the package, and deletes the configuration file. |

## Properties

| Property | Type | Default | Description |
| --- | --- | --- | --- |
| `servers` | Hash | `{ 'pool.ntp.org' => 'iburst' }` | NTP servers to configure, keyed by hostname with option strings as values. |
| `pools` | Hash | `{}` | NTP pools to configure, keyed by hostname with option strings as values. |
| `allow` | Array | `[]` | Networks or hosts allowed to query the local chrony server. |
| `deny` | Array | `[]` | Networks or hosts denied access to the local chrony server. |
| `driftfile` | String | platform-specific | Drift file path. Defaults to `/var/lib/chrony/drift` on RHEL family and `/var/lib/chrony/chrony.drift` on Debian family. |
| `log_dir` | String | `'/var/log/chrony'` | Directory used for chrony log output. |
| `config_group` | String | platform-specific | Group that owns the configuration file. |
| `config_mode` | String | platform-specific | Configuration file permissions as a four-digit octal string, such as `'0600'`. |
| `extra_config` | Array | `[]` | Raw configuration lines appended to the generated chrony configuration file. |

## Source and clock controls

Use each setting in one place. Remove matching entries from `extra_config` when switching
to the structured properties. Check the local chrony version for supported log categories.

| Property | Behaviour |
| --- | --- |
| `peers` | Map peer names to option strings for symmetric associations. |
| `makestep` | Threshold in seconds and update count, default `1.0 3`. Use false to disable clock steps. |
| `rtcsync` | Enable kernel RTC synchronisation by default. Set false to omit it. |
| `minsources` | Minimum number of selectable time sources. |
| `maxjitter` | Reject sources with jitter above this many seconds. |
| `reselectdist` | Extra distance in seconds applied to competing sources to limit switching. |
| `stratumweight` | Distance in seconds per stratum level. Zero ignores stratum when ranking sources. |
| `combinelimit` | Limit the relative distance of sources combined with the selected source. Zero disables combining. |
| `corrtimeratio` | Positive ratio of correction time to the polling interval. |
| `maxdistance` | Maximum root distance in seconds. |
| `maxupdateskew` | Maximum frequency estimation error in parts per million. |
| `port` | NTP listening port. Zero disables listening. |
| `cmdport` | Command listening port. Zero disables the UDP command socket. |
| `bindaddress` | IP address for NTP listening. |
| `log_types` | Array of log categories such as tracking and statistics. |

## Examples

### Basic usage

```ruby
chrony_config 'default' do
  action :create
end
```

### Configuration file permissions

The configuration file is owned by `root`. On Amazon Linux and RHEL family
systems from version 10, the default group is `chrony` and the mode is `0640`
so that the service account can read the file. Other platforms default to
group `root` and mode `0600`. You can override either setting independently.
Keep group read access when the service reads the file as an unprivileged user.

For example, to set the group on an AlmaLinux 9 system with owner-only access:

```ruby
chrony_config 'default' do
  config_group 'chrony'
  config_mode '0600'
end
```

### Server configuration

```ruby
chrony_config 'server' do
  servers(
    'ntp1.example.com' => 'iburst',
    'ntp2.example.com' => 'iburst'
  )
  allow ['192.168.1.0/24']
  action :create
end
```
