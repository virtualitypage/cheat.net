#!/bin/bash

read -rp "system log ファイルを指定して下さい: " sub_file

rm_name="${sub_file#*logs_}"   # ${parameter#*pattern/string}：parameter(文字列や変数)に対して pattern に先頭一致(ワイルドカードで先頭から指定部分までを含む)した部分を削除
file_date_YM="${rm_name%.csv}" # ${parameter%pattern/string} ：parameter(文字列や変数)に対して pattern に後方一致した部分を削除　※空文字への置換ではないためスラッシュは不要

current_dir=$(cd "$(dirname "$0")" && pwd)
volume_name=${current_dir//\/Volumes\/}; volume_name=${volume_name/\/*/};
audit_log_path="/Volumes/$volume_name/ops/audit_log"

function Fortigate50E () {
  mid_file="$audit_log_path/検知したログ一覧_$file_date_YM($file_name).csv"
  main_file="$audit_log_path/検知したログ一覧(プライオリティ別)_$file_date_YM($file_name).csv"

  sed -E -e '/authpriv/d' \
         -e 's|: bg [0-9]+:|: bg XXX:|g' \
         -e 's|\[[0-9]+\]|[XXXX]|g' \
         -e 's|wan \([0-9]+\)|wan (XXXX)|g' \
         -e 's|LastStreamID=[0-9]+|LastStreamID=XXX|g' \
         -e 's|LocalBackend in [0-9]+ms|LocalBackend in XXXms|g' \
         -e 's|\(irq=[0-9]+\)|\(irq=XX\)|g' \
         -e 's|\[[0-9]+ms\]|[XXms]|g' \
         -e 's|after [0-9]+ failures and [0-9]+m[0-9]+s|after X failures and XXmXXs|g' \
         -e 's|after [0-9]+ failures and [0-9]+s|after X failures and XXs|g' \
         -e 's|after [0-9]+.[0-9]+s|after XX.XXXs|g' \
         -e 's|age [0-9]+h[0-9]+m[0-9]+s|age XXhXXmXXs|g' \
         -e 's|age [0-9]+m[0-9]+s|age XXmXXs|g' \
         -e 's|age [0-9]+s|age XXs|g' \
         -e 's|bart table size: [0-9]+|bart table size: XX|g' \
         -e 's|connGen=[0-9]+|connGen=XX|g' \
         -e 's|cr[0-9]+h[0-9]+m[0-9]+s|crXXhXXmXXs|g' \
         -e 's|cr[0-9]+m[0-9]+s|crXXmXXs|g' \
         -e 's|cr[0-9]+s|crXXs|g' \
         -e 's|derp conns: derp-[0-9]+|derp conns: derp-XX|g' \
         -e 's|derp-[0-9]+=|derp-XX=|g' \
         -e 's|derp=#[0-9]+|derp=#XX|g' \
         -e 's|device number [0-9]+|device number XX|g' \
         -e 's|from derp-[0-9]+|from derp-XX|g' \
         -e 's|kernel: \[.*[0-9].[0-9]\]|kernel: [XXXX.XXXX]|g' \
         -e 's|kernel: \[[0-9]+.[0-9]+\]|kernel: [XXXX.XXXX]|g' \
         -e 's|last fsck: [0-9]+|last fsck: X|g' \
         -e 's|lastRecv=[0-9]+h[0-9]+m[0-9]+s|lastRecv=XXhXXmXXs|g' \
         -e 's|lastRecv=[0-9]+m[0-9]+s|lastRecv=XXmXXs|g' \
         -e 's|lastRecv=[0-9]+s|lastRecv=XXs|g' \
         -e 's|lastseen=[0-9]+m[0-9]+s|lastseen=XXmXXs|g' \
         -e 's|log upload of [0-9]+ bytes|log upload of XXX bytes|g' \
         -e 's|logical offset [0-9]+ with max blocks [0-9]+ with error [0-9]+|logical offset XXXXX with max blocks XXX with error XXX|g' \
         -e 's|magicsock: derp-[0-9]+|magicsock: derp-XX|g' \
         -e 's|notice: \([0-9]+\)|notice: \(XXX\)|g' \
         -e 's|pid [0-9]+|pid XXXX|g' \
         -e 's|server-requested [0-9]+.[0-9]+\s ...|server-requested X.XXXXXXXXXs ...|g' \
         -e 's|size: [0-9]+.[0-9]+KB|size: XXX.XKB|g' \
         -e 's|size: [0-9]+.[0-9]+MB|size: XXX.XMB|g' \
         -e 's|time [0-9]+:|time XXXXX:|g' \
         -e 's|to derp-[0-9]+|to derp-XX|g' \
         -e 's|wr[0-9]+h[0-9]+m[0-9]+s|wrXXhXXmXXs|g' \
         -e 's|wr[0-9]+m[0-9]+s|wrXXmXXs|g' \
         -e 's|wr[0-9]+ms|wrXXms|g' \
         -e 's|wr[0-9]+s|wrXXs|g' "$audit_log_path/$sub_file" | sort -u > "$mid_file"

  # grep コマンドの正規表現について
  # \.：正規表現の任意の1文字（.）ではなく純粋なピリオド記号に限定する
  # \b：単語境界を設けて指定文字列の後に続くアルファベットなどを除外する
  {
    echo -e "Critical（クリティカルな状態）"
    grep -E '\.crit\b' "$mid_file" | sort -u
    echo -e "\nError（エラー状態）"
    grep -E '\.err\b' "$mid_file" | sort -u
    echo -e "\nWarning（警告メッセージ）"
    grep -E '\.warn\b' "$mid_file" | sort -u
    echo -e "\nNotice（正常だが注意を要する状態）"
    grep -E '\.notice\b' "$mid_file" | sort -u
    echo -e "\nInformational（情報メッセージ）"
    grep -E '\.info\b' "$mid_file" | sort -u
    echo -e "\nDebug（デバッグメッセージ）"
    grep -E '\.debug\b' "$mid_file" | sort -u
  } >> "$main_file"
  rm "$mid_file"
}

function GL_MT3000 () {
  mid_file="$audit_log_path/検知したログ一覧_$file_date_YM($file_name).csv"
  main_file="$audit_log_path/検知したログ一覧(プライオリティ別)_$file_date_YM($file_name).csv"

  sed -i '' -E -e '/] sp : /d' \
               -e '/] x[0-9]+.*:/d' \
               -e '/authpriv/d' \
               -e '/kern.info kernel: \[[0-9]+.[0-9]+\] \[.*\]/d' \
               -e 's|---\[ end trace [0-9].* \]---|---\[ end trace XXXXXXXXXXXXXXXX \]---|g' \
               -e 's|---\[ end trace [a-z].* \]---|---\[ end trace XXXXXXXXXXXXXXXX \]---|g' \
               -e 's|ACSChListNum = [0-9]+, ACSChBW = [0-9]+|ACSChListNum = XX, ACSChBW = XX|g' \
               -e 's|AdGuardHome\[[0-9]+\]|AdGuardHome\[XXXX\]|g' \
               -e 's|Alg=[0-9]+, Status=[0-9]+|Alg=XX, Status=XX|g' \
               -e 's|BT=\[[0-9]+\] FM=\[[0-9]+\] GPS=\[[0-9]+\] WF=\[[0-9]+\] CONNINFRA=\[XX\]|BT=\[XX\] FM=\[XX\] GPS=\[X\] WF=\[XX\] CONNINFRA=\[XX\]|g' \
               -e 's|BandIdx = [0-9]+, PhyMode = [0-9]+, ChListNum = [0-9]+:|BandIdx = XX, PhyMode = XX, ChListNum = XX:|g' \
               -e 's|BandIdx: [0-9]+|BandIdx: XX|g' \
               -e 's|BcnCheck start after [0-9]+ ms|BcnCheck start after XXXX ms|g' \
               -e 's|BcnInitedRnd = [0-9]+|BcnInitedRnd = XXXXXXXX|g' \
               -e 's|Busy Time = .*[0-9]+,|Busy Time = XXXX,|g' \
               -e 's|CN=Server-[0-9]+-[0-9]+a|CN=Server-XXXXX-XXa|g' \
               -e 's|CacheIdx=[0-9]+|CacheIdx=XX|g' \
               -e 's|ChListNum56G = [0-9]+|ChListNum56G = XX|g' \
               -e 's|ContTxFailCntTotal = [0-9]+, ContTxFailCnt300ms = [0-9]+|ContTxFailCntTotal = XX, ContTxFailCnt300ms = XX|g' \
               -e 's|DMA32 free:[0-9]+kB|DMA32 free:XXXXXkB|g' \
               -e 's|DMA32 zone: [0-9]+ pages|DMA32 zone: XXXX pages|g' \
               -e 's|DbdcIdx=[0-9]+|DbdcIdx=XX|g' \
               -e 's|DefaultKeyId= [0-9]+|DefaultKeyId= XX|g' \
               -e 's|FRAG TTL expired i=[0-9]+|FRAG TTL expired i=XX|g' \
               -e 's|FallBack=[0-9]+ \(remaining [0-9]+ ms\)|FallBack=XX \(remaining XXXX ms\)|g' \
               -e 's|Freeing previous Debug BA Rec [0-9]+.*"$|Freeing previous Debug BA Rec XXXXXXXXXXXXXXXX"|g' \
               -e 's|ID=[0-9]+|ID=XXXX|g' \
               -e 's|Killed process [0-9]+|Killed process XXXX|g' \
               -e 's|LEN=[0-9]+|LEN=XXXX|g' \
               -e 's|LinkToOmacIdx = [0-9]+|LinkToOmacIdx = XX|g' \
               -e 's|LinkToWdevType = [0-9]+|LinkToWdevType = XX|g' \
               -e 's|MFPC=[0-9]+|MFPC=XX|g' \
               -e 's|OmacIdx = [0-9]+|OmacIdx = XX|g' \
               -e 's|PID [0-9]+|PID XXXX|g' \
               -e 's|PID: [0-9]+|PID: XXXX|g' \
               -e 's|PMF_PeerAction Action=[0-9]+|PMF_PeerAction Action=XX|g' \
               -e 's|S97gl_nas_sys:  [0-9]+|S97gl_nas_sys:  XXXX|g' \
               -e 's|S97gl_nas_sys: [0-9]+|S97gl_nas_sys:  XXXX|g' \
               -e 's|SubType=[0-9]+|SubType=XX|g' \
               -e 's|TxPowerPercentEn = [0-9]+|TxPowerPercentEn = XX|g' \
               -e 's|WDEV_TYPE:[0-9]+|WDEV_TYPE:XX|g' \
               -e 's|[0-9]+ total pagecache pages|XXXX total pagecache pages|g' \
               -e 's|[0-9]+ variation\(s\)|XX variation\(s\)|g' \
               -e 's|\(Status=[0-9]+\)...|\(Status=XX)...|g' \
               -e 's|\(gl-ngx-session:.*[0-9]+\)|\(gl-ngx-session:XXX\)|g' \
               -e 's|\(may be a replay\): \[ #[0-9]+ \]|\(may be a replay\): \[ #XXXXXXX \]|g' \
               -e 's|\[Server-[0-9]+-[0-9]+a\]|\[Server-XXXXX-XXa\]|g' \
               -e 's|\[[0-9]+/[0-9]+/[0-9]+ [0-9]+:[0-9]+:[0-9]+.[0-9]+, .*0\]|\[YYYY/MM/DD HH:MM:SS.ffffff, 0\]|g' \
               -e 's|\[[0-9]+:[0-9]+:[0-9]+.[0-9]+\]|\[HH:MM:SS.fff\]|g' \
               -e 's|\]: [0-9]+ 127.0.0.1/[0-9]+|\]: XXX 127.0.0.1/XXXXX|g' \
               -e 's|\]: [0-9]+ ::1/[0-9]+|\]: XXX ::1/XXXXX|g' \
               -e 's|\]=[0-9]+, bw_grp=[0-9]+ omac=[0-9]+|\]=XX, bw_grp=XX omac=XX|g' \
               -e 's|active_anon:[0-9]+ inactive_anon:[0-9]+|active_anon:XXXXX inactive_anon:XXX|g' \
               -e 's|active_anon:[0-9]+kB inactive_anon:[0-9]+kB|active_anon:XXXXXkB inactive_anon:XXXXkB|g' \
               -e 's|active_file:[0-9]+ inactive_file:[0-9]+ isolated_file:[0-9]+|active_file:XXX inactive_file:XXX isolated_file:XXX|g' \
               -e 's|active_file:[0-9]+kB inactive_file:[0-9]+kB|active_file:XXXXXkB inactive_file:XXXXXkB|g' \
               -e 's|anon-rss:[0-9]+kB,|anon-rss:XXXXXkB,|g' \
               -e 's|apidx=[0-9]+,|apidx=XX,|g' \
               -e 's|apidx=[0-9]+|apidx=XX|g' \
               -e 's|assign slot_id:[0-9]+ for entry: [0-9]+!|assign slot_id:XX for entry: XX!|g' \
               -e 's|avahi-daemon\[[0-9]+\]|avahi-daemon\[XXXX\]|g' \
               -e 's|band_idx: [0-9]+, level_idx: [0-9]+, duty: [0-9]+|band_idx: XX, level_idx: XX, duty:XX|g' \
               -e 's|band_idx: [0-9]+, protection_type: [0-9]+, trigger_type: [0-9]+|band_idx: XX, protection_type: XX, trigger_type: XX|g' \
               -e 's|band_idx:[0-9]+ pwr:[0-9]+|band_idx:XX pwr:XX|g' \
               -e 's|bss not ready \(state:[0-9]+|bss not ready \(state:XX|g' \
               -e 's|cachesize [0-9]+|cachesize XXXX|g' \
               -e 's|collectd\[[0-9]+\]|collectd\[XXXX\]|g' \
               -e 's|configure ring [0-9]+ setting|configure ring XX setting|g' \
               -e 's|cookie is [0-9]+.|cookie is XXXXXXXXXX.|g' \
               -e 's|crash loop [0-9]+ crashes|crash loop XX crashes|g' \
               -e 's|crond\[[0-9]+\]|crond\[XXXX\]|g' \
               -e 's|current sync CR = 0x[0-9]+|current sync CR = 0xX|g' \
               -e 's|device number [0-9]+|device number XX|g' \
               -e 's|dhcp.cfg01411c - [0-9]+ addresses|dhcp.cfg01411c - XX addresses|g' \
               -e 's|dhcp.ovpnclient1 - [0-9]+ addresses|dhcp.ovpnclient1 - XX addresses|g' \
               -e 's|diff: [0-9]+ msec|diff: XXX msec|g' \
               -e 's|dnsmasq-dhcp\[[0-9]+\]|dnsmasq-dhcp\[XXXX\]|g' \
               -e 's|dnsmasq\[[0-9]+\]|dnsmasq\[XXXX\]|g' \
               -e 's|eco\[[0-9]+\]|eco\[XXXX\]|g' \
               -e 's|erase counter: [0-9]+/[0-9]+|erase counter: XXX/XXX|g' \
               -e 's|file-rss:[0-9]+kB|file-rss:XXkB|g' \
               -e 's|found [0-9]+ networks|found XX networks|g' \
               -e 's|found non-occupied aid:[0-9]+|found non-occupied aid:XX|g' \
               -e 's|free:[0-9]+ free_pcp:[0-9]+|free:XXXX free_pcp:XXX|g' \
               -e 's|free_pcp:[0-9]+kB local_pcp:[0-9]+kB|free_pcp:XXXkB local_pcp:XXXkB|g' \
               -e 's|gl-repeater\[[0-9]+\]|gl-repeater\[XXXX\]|g' \
               -e 's|instance[0-9]+|instanceXX|g' \
               -e 's|isolated\(file\):[0-9]+kB|isolated\(file\):XXXkB|g' \
               -e 's|kernel: \[.*[0-9].[0-9]\]|kernel: [XXXX.XXXX]|g' \
               -e 's|kernel: \[[0-9]+.[0-9]+\]|kernel: [XXXX.XXXX]|g' \
               -e 's|kernel_stack:[0-9]+kB pagetables:[0-9]+kB|kernel_stack:XXXXkB pagetables:XXXXkB|g' \
               -e 's|line [0-9]+|line XX|g' \
               -e 's|logical block [0-9]+|logical block XXXXXXXXX|g' \
               -e 's|mapped:[0-9]+ shmem:[0-9]+ pagetables:[0-9]+|mapped:XXXX shmem:XXXX pagetables:XXX|g' \
               -e 's|mapped:[0-9]+kB dirty:[0-9]+kB|mapped:XXXXXkB dirty:XXXXXkB|g' \
               -e 's|mark=[0-9]+ use=1|mark=XX use=1|g' \
               -e 's|mbss_idx:[0-9]+, CfgMode:[0-9]+|mbss_idx:XX, CfgMode:XX|g' \
               -e 's|min/avg/max = [0-9]+.[0-9]+/[0-9]+.[0-9]+/[0-9]+.[0-9]+ ms|min/avg/max = X.XXX/X.XXX/X.XXX ms|g' \
               -e 's|nmbd\[[0-9]+\]|nmbd\[XXXX\]|g' \
               -e 's|ntfs-3g\[[0-9]+\]|ntfs-3g\[XXXX\]|g' \
               -e 's|odhcp6c\[[0-9]+\]|odhcp6c\[XXXX\]|g' \
               -e 's|odhcpd\[[0-9]+\]|odhcpd\[XXXX\]|g' \
               -e 's|ovpnclient \([0-9]+\)|ovpnclient \(XXXX\)|g' \
               -e 's|ovpnclient1\[[0-9]+\]|ovpnclient1\[XXXX\]|g' \
               -e 's|ovpnclient\[[0-9]+\]|ovpnclient\[XXXX\]|g' \
               -e 's|ovpnserver\[[0-9]+\]|ovpnserver\[XXXX\]|g' \
               -e 's|packet id [0-9]+|packet id XXXX|g' \
               -e 's|peer-id [0-9]+|peer-id XX|g' \
               -e 's|peer-id: [0-9]+|peer-id: XX|g' \
               -e 's|pgtables:[0-9]+kB|pgtables:XXXkB|g' \
               -e 's|phys_seg [0-9]+|phys_seg XX|g' \
               -e 's|pid [0-9]+|pid XXXX|g' \
               -e 's|pid,[0-9]+|pid,XXXX|g' \
               -e 's|pid=[0-9]+|pid=XXXX|g' \
               -e 's|protocol family [0-9]+|protocol family XX|g' \
               -e 's|read /etc/ethers - [0-9]+ addresses|read /etc/ethers - XX addresses|g' \
               -e 's|read /etc/hosts - [0-9]+ addresses|read /etc/hosts - XX addresses|g' \
               -e 's|read /tmp/hosts/dhcp.cfg01411c.6034 - [0-9]+ addresses|read /tmp/hosts/dhcp.cfg01411c.6034 - XX addresses|g' \
               -e 's|read /tmp/hosts/dhcp.cfg01411c.7306 - [0-9]+ addresses|read /tmp/hosts/dhcp.cfg01411c.7306 - XX addresses|g' \
               -e 's|read /tmp/hosts/odhcpd - [0-9]+ addresses|read /tmp/hosts/odhcpd - XX addresses|g' \
               -e 's|read udp 192.168.1.10:[0-9]+|read udp 192.168.1.10:XXXXX|g' \
               -e 's|reason=[0-9]+|reason=XX|g' \
               -e 's|receive DE-AUTH\(seq-[0-9]+\)|receive DE-AUTH\(seq-XXXX\)|g' \
               -e 's|region [0-9]+|region XX|g' \
               -e 's|register \([0-9]+\)|register \(XX\)|g' \
               -e 's|rsyncd\[[0-9]+\]|rsyncd\[XXXX\]|g' \
               -e 's|sSMTP\[[0-9]+\]|sSMTP\[XXXX\]|g' \
               -e 's|sector [0-9]+|sector XXXXXXXXXX|g' \
               -e 's|seq=0 ttl=64 time=[0-9]+.[0-9]+ ms|seq=0 ttl=64 time=X.XXX ms|g' \
               -e 's|set null \([0-9]+\)|set null \(XX\)|g' \
               -e 's|shmem-rss:[0-9]+kB|shmem-rss:XXkB|g' \
               -e 's|shmem:[0-9]+kB|shmem:XXXXXkB|g' \
               -e 's|slab_reclaimable:[0-9]+ slab_unreclaimable:[0-9]+|slab_reclaimable:XXXX slab_unreclaimable:XXXXX|g' \
               -e 's|smbd\[[0-9]+\]|smbd\[XXXX\]|g' \
               -e 's|sp : ffffffc01[0-9].*ad0|sp : ffffffc01XXXXad0|g' \
               -e 's|sport=[0-9]+ dport=[0-9]+ packets=[0-9]+ bytes=[0-9]+|sport=XXXXX dport=XXXXX packets=XXX bytes=XXX|g' \
               -e 's|switch in [0-9]+ seconds...|switch in XX seconds...|g' \
               -e 's|tag length = [0-9]+|tag length = XX|g' \
               -e 's|total length = [0-9]+|total length = XX|g' \
               -e 's|total-vm:[0-9]+kB,|total-vm:XXXXXXXkB,|g' \
               -e 's|trigger_temp: [0-9]+, restore_temp: [0-9]+, recheck_time: [0-9]+|trigger_temp: XXX, restore_temp: XXX, recheck_time: XX|g' \
               -e 's|ucBandIdx = [0-9]+|ucBandIdx = XX|g' \
               -e 's|ucPowerDrop = [0-9]+|ucPowerDrop = XX|g' \
               -e 's|unevictable:0 dirty:[0-9]+|unevictable:0 dirty:XXXX|g' \
               -e 's|unknown action type \([0-9]+\).|unknown action type \(XXX\).|g' \
               -e 's|urandom_seed\[[0-9]+\]|urandom_seed\[XXXX\]|g' \
               -e 's|usbmuxd\[[0-9]+\]|usbmuxd\[XXXX\]|g' \
               -e 's|validate_nla: [0-9]+|validate_nla: XX|g' \
               -e 's|wan \([0-9]+\)|wan (XXXX)|g' \
               -e 's|wan6 \([0-9]+\)|wan6 (XXXX)|g' \
               -e 's|warp,[0-9]+,0||warp,XXXX,0|g' \
               -e 's|wcid = [0-9]+, free_token_cnt = [0-9]+|wcid = XX, free_token_cnt = XXXX|g' \
               -e 's|wcid=[0-9]+|wcid=XX|g' \
               -e 's|wcid[0-9]+ exist in Band[0-9]+ but Recv Band[0-9]+, CH[0-9]+|wcidXX exist in BandX but Recv BandX, CHXX|g' \
               -e 's|wdev idx = [0-9]+|wdev idx = XX|g' \
               -e 's|wdev_func_idx=[0-9]+|wdev_func_idx=XX|g' \
               -e 's|wdev_idx:[0-9]+.|wdev_idx:XX.|g' \
               -e 's|wdev_idx=[0-9]+|wdev_idx=XX|g' \
               -e 's|within [0-9]+ sec|within XXX sec|g' \
               -e 's|write udp 192.168.1.10:[0-9]+|write udp 192.168.1.10:XXXXX|g' \
               -e 's|writepending:[0-9]+kB|writepending:XXXXXkB|g' \
               -e 's|wtbl_idx:[0-9]+|wtbl_idx:XX|g' "$audit_log_path/$sub_file"
  # 単体でないと置き換えられない
  sed 's|dns-query?dns=.*:|dns-query?dns=XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX\\"":|g' "$audit_log_path/$sub_file" | sort -u > "$mid_file"

  # grep コマンドの正規表現について
  # \.：正規表現の任意の1文字（.）ではなく純粋なピリオド記号に限定する
  # \b：単語境界を設けて指定文字列の後に続くアルファベットなどを除外する
  {
    echo -e "Critical（クリティカルな状態）"
    grep -E '\.crit\b' "$mid_file" | sort -u
    echo -e "\nError（エラー状態）"
    grep -E '\.err\b' "$mid_file" | sort -u
    echo -e "\nWarning（警告メッセージ）"
    grep -E '\.warn\b' "$mid_file" | sort -u
    echo -e "\nNotice（正常だが注意を要する状態）"
    grep -E '\.notice\b' "$mid_file" | sort -u
    echo -e "\nInformational（情報メッセージ）"
    grep -E '\.info\b' "$mid_file" | sort -u
    echo -e "\nDebug（デバッグメッセージ）"
    grep -E '\.debug\b' "$mid_file" | sort -u
  } >> "$main_file"
  rm "$mid_file"
}

file_name="${sub_file/#*\//}" # フルパスを除去
file_name="${file_name/_*/}"

case $file_name in
  FortiGate50E)
    Fortigate50E
  ;;
  GL-MT3000)
    GL_MT3000
  ;;
esac
