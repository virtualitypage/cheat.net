#!/bin/bash

current_dir=$(cd "$(dirname "$0")" && pwd)
volume_name=${current_dir//\/Volumes\/}; volume_name=${volume_name/\/*/};
volume_path="/Volumes/$volume_name"

function stream_editor () {
  sed -i '' -E -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ Backend:|: Backend:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ Bringing WireGuard device up...|: Bringing WireGuard device up...|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ Bringing router up...|: Bringing router up...|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ Clearing router settings...|: Clearing router settings...|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ Creating WireGuard device...|: Creating WireGuard device...|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ EditPrefs:|: EditPrefs:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ Engine created.|: Engine created.|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ LinkChange:|: LinkChange:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ LogID:|: LogID:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ Program starting:|: Program starting:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ RAW-STDERR:|: RAW-STDERR:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ Rebind;|: Rebind;|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ Received error:|: Received error:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ Reconfig\(down\):|: Reconfig\(down\):|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ Starting network monitor...|: Starting network monitor...|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ Start|: Start|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ Switching ipn state NoState|: Switching ipn state NoState|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ Switching ipn state Running|: Switching ipn state Running|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ Switching ipn state Starting|: Switching ipn state Starting|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ Switching ipn state Stopped|: Switching ipn state Stopped|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ \[RATELIMIT\] format|: \[RATELIMIT\] format|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ active login:|: active login:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ bootstrapDNS|: bootstrapDNS|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ canceling captive portal context|: canceling captive portal context|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ control:|: control:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ derphttp.Client.Connect:|: derphttp.Client.Connect:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ derphttp.Client.Recv:|: derphttp.Client.Recv:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ derphttp.Client.Send:|: derphttp.Client.Send:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ dns udp query:|: dns udp query:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ dns:|: dns:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ envknob:|: envknob:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ external route:|: external route:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ flushing log.|: flushing log.|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ got LocalBackend|: got LocalBackend|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ health:|: health:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ health\(|: health\(|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ ipnext: active extensions:|: ipnext: active extensions:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ link state:|: link state:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ logger closing down|: logger closing down|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ logpolicy:|: logpolicy:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ logtail started|: logtail started|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ logtail:|: logtail:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ magicsock:|: magicsock:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ monitor:|: monitor:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ netcheck:|: netcheck:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ offline auto-update:|: offline auto-update:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ onPortUpdate\(|: onPortUpdate\(|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ open-conn-track:|: open-conn-track:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ peerapi:|: peerapi:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ pm:|: pm:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ portmapper:|: portmapper:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ post-rebind|: post-rebind|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ router:|: router:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ tailscaled got signal terminated;|: tailscaled got signal terminated;|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ trample:|: trample:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ transitioning to running;|: transitioning to running;|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ trying bootstrapDNS\(|: trying bootstrapDNS\(|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ tsdial:|: tsdial:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ wg:|: wg:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ wgengine status error:|: wgengine status error:|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ wgengine.NewUserspaceEngine|: wgengine.NewUserspaceEngine|g" \
               -e "s|: $log_date [0-9]+:[0-9]+:[0-9]+ wgengine:|: wgengine:|g" "$volume_path/ops/audit_log/$date/$archive_name/$date/system.csv"
}

read -p "シスログの日付を入力 [ YYYY-MM-DD ]: " date

archive_name_array=(
  archive_FortiGate50E
  archive_GL-MT3000
)

for archive_name in "${archive_name_array[@]}"; do
  export date archive_name
  stream_editor
  log_date=$(date -j -v+1d -f "%Y-%m-%d" "$date" +%Y-%m-%d)
  export log_date
  stream_editor
done
