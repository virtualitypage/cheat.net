#!/bin/bash

today=$(date '+%Y-%m-%d')
SetFile_today=$(date '+%m/%d/%Y')
first_date=$(date -v1d '+%Y-%m-%d')
yesterday=$(date -v-1d '+%Y-%m-%d')
two_days_ago=$(date -v-2d '+%Y-%m-%d')
year="${yesterday//-*}"
month=$(date -v-1d '+%m')
day=$(date -v-1d '+%d')

current_dir=$(cd "$(dirname "$0")" && pwd)
volume_path="/Volumes/DevOps"
date_dir="$volume_path/$yesterday"
GoogleDrivePath=$(find "$HOME/Library/CloudStorage" -type d -name "GoogleDrive-*@gmail.com" 2>/dev/null)
GoogleDrivePath=$(find "$GoogleDrivePath" -type d -name "添付ファイル" 2>/dev/null | awk 'NR == 1')
github_path=$(find $volume_path -type d -name "GitHub" 2>/dev/null | awk 'NR == 1')
github="$github_path/GL-MT3000_Internal/var/log/data/gl-mt3000"

GL_MT3000_zip="$GoogleDrivePath/archive_${yesterday}_GL-MT3000.tar.gz"
FortiGate50E_zip="$GoogleDrivePath/archive_${yesterday}_FortiGate50E.tar.gz"
querylog_zip="$GoogleDrivePath/querylog_$yesterday.json.tar.gz"
audit_log_path="$volume_path/ops/audit_log"

mkdir -p "$date_dir" 2>/dev/null
cd "$current_dir" || exit

function automated_routine_task () {
  echo -e "\033[1;36mINFO: Google Drive から tar アーカイブを $current_dir に展開中...\033[0m"
  tar -zxf "$GL_MT3000_zip" -C "$current_dir"
  tar -zxf "$FortiGate50E_zip" -C "$current_dir"
  tar -zxf "$querylog_zip" -C "$current_dir"

  echo -e "\033[1;32mSUCCESS: tar アーカイブを $current_dir に展開完了\033[0m"; echo

  # 起動ログがあるかを事前にルータでフラグ建てしておくこと。それの有無で指定ログファイルの内容を結合という形で取得する

  echo -e "\033[1;36mINFO: archive 配下のファイルを整理・転送中...\033[0m"
  rm -rf "archive_${yesterday}_GL-MT3000.tar.gz" \
         "archive_${yesterday}_FortiGate50E.tar.gz" \
         "querylog_$yesterday.json.tar.gz"

  # ファイルの末尾にある空行を置換により削除
  tmpfile=$(mktemp)
  find archive_GL-MT3000/* -type f -maxdepth 1 > "$tmpfile"
  while IFS= read -r log_file || [[ -n $log_file ]]; do
    body=$(cat "$log_file")
    body=$(perl -pe 'chomp if eof' <<< "$body")
    echo "$body" | perl -pe 'chomp if eof' >> "$log_file.tmp"
    mv "$log_file.tmp" "$log_file"
  done < "$tmpfile"

  tmpfile=$(mktemp)
  find archive_FortiGate50E/* -type f -maxdepth 1 > "$tmpfile"
  while IFS= read -r log_file || [[ -n $log_file ]]; do
    body=$(cat "$log_file")
    body=$(perl -pe 'chomp if eof' <<< "$body")
    echo "$body" | perl -pe 'chomp if eof' >> "$log_file.tmp"
    mv "$log_file.tmp" "$log_file"
  done < "$tmpfile"

  # AdGuardHome ／ kernel ／ tailscaled ログの不要なタイムスタンプ(UTC 0)を除去・置換するコマンドを生成
  AGH_replace_1=()
  AGH_replace_2=()
  AGH_log_array=$(grep "user.notice AdGuardHome" "archive_GL-MT3000/$yesterday/system.csv")

  while read -r log; do
    # date_UTC=$(echo "$log" | awk 'match($0, /[0-9]{4}\/[0-9]{2}\/[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}/) {print substr($0, RSTART, RLENGTH)}')
    date_UTC=$(echo "$log" | awk 'match($0, /AdGuardHome\[[0-9]+\]: ([0-9]{4}\/[0-9]{2}\/[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2})/) { print substr($0, RSTART, RLENGTH) }' | awk '{ print "", $2, $3 }')
    AGH_replace_1+=$(echo "-e 's|]:$date_UTC\..* ERROR|]: ERROR|g' " | tr -d '\n')
    AGH_replace_2+=$(echo "-e 's|]:$date_UTC\..* Failed|]: Failed|g' " | tr -d '\n')
  done <<< "$AGH_log_array"
  echo -e "#!/bin/bash\n\nsed -i '' $AGH_replace_1$audit_log_path/$yesterday/archive_GL-MT3000/$yesterday/system.csv" > "$audit_log_path/GL-MT3000_UTC_remove_$yesterday.command"
  echo -e "\nsed -i '' $AGH_replace_2$audit_log_path/$yesterday/archive_GL-MT3000/$yesterday/system.csv" >> "$audit_log_path/GL-MT3000_UTC_remove_$yesterday.command"

  # 変換後の時刻が不正確のため廃案
  # uptime_GL_MT3000=$(tail -n 1 archive_GL-MT3000/uptime)
  # kernel_replace_GL_MT3000=()
  # kernel_log_array_GL_MT3000=$(grep "kernel: \[" "archive_GL-MT3000/$yesterday/system.csv")

  # while read -r log; do
  #   second_GL_MT3000=$(echo "$log" | sed -e 's|^.*kernel: \[||g' -e 's|\..*||g')
  #   epoch_sec_GL_MT3000=$(date -j -f "%Y-%m-%d %H:%M:%S" "$uptime_GL_MT3000" "+%s") # カーネル起動時刻をエポック秒に変換
  #   epoch_GL_MT3000=$(echo $(( $epoch_sec_GL_MT3000 + $second_GL_MT3000 ))) # カーネル起動してから経過した秒数（モノトニック時間）を足す
  #   date_GL_MT3000=$(LANG=C date -r $epoch_GL_MT3000 +"%a %b %d %H:%M:%S %Y") # 出力形式: ddd MMM DD YYYY HH:MM:SS
  #   kernel_replace_GL_MT3000+=$(echo "-e 's|kernel: \[.*$second_GL_MT3000\..*\]|kernel: \[$date_GL_MT3000]|g' " | tr -d '\n')
  # done <<< "$kernel_log_array_GL_MT3000"
  # echo -e "\n\nsed -i '' $kernel_replace_GL_MT3000$volume_path/ops/$yesterday/archive_GL-MT3000/$yesterday/system.csv" >> "$volume_path/ops/GL-MT3000_UTC_remove_$yesterday.command"

  tailscale_replace=()
  tailscale_log_array=$(grep "daemon.err tailscaled" "archive_FortiGate50E/$yesterday/system.csv")

  while read -r log; do
    # date_UTC=$(echo "$log" | awk 'match($0, /[0-9]{4}\/[0-9]{2}\/[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}/) {print substr($0, RSTART, RLENGTH)}')
    date_UTC=$(echo "$log" | awk 'match($0, /tailscaled\[[0-9]+\]: ([0-9]{4}\/[0-9]{2}\/[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2})/) { print substr($0, RSTART, RLENGTH) }' | awk '{ print "", $2, $3 }')
    tailscale_replace+=$(echo "-e 's|]:$date_UTC|]:|g' " | tr -d '\n')
  done <<< "$tailscale_log_array"
  echo -e "#!/bin/bash\n\nsed -i '' $tailscale_replace$audit_log_path/$yesterday/archive_FortiGate50E/$yesterday/system.csv" > "$audit_log_path/FortiGate50E_UTC_remove_$yesterday.command"

  # 変換後の時刻が不正確のため廃案
  # uptime_FortiGate50E=$(tail -n 1 archive_FortiGate50E/uptime)
  # kernel_replace_FortiGate50E=()
  # kernel_log_array_FortiGate50E=$(grep "kernel: \[" "archive_FortiGate50E/$yesterday/system.csv")

  # while read -r log; do
  #   second_FortiGate50E=$(echo "$log" | sed -e 's|^.*kernel: \[||g' -e 's|\..*||g')
  #   epoch_sec_FortiGate50E=$(date -j -f "%Y-%m-%d %H:%M:%S" "$uptime_FortiGate50E" "+%s") # カーネル起動時刻をエポック秒に変換
  #   epoch_FortiGate50E=$(echo $(( $epoch_sec_FortiGate50E + $second_FortiGate50E ))) # カーネル起動してから経過した秒数（モノトニック時間）を足す
  #   date_FortiGate50E=$(LANG=C date -r $epoch_FortiGate50E +"%a %b %d %H:%M:%S %Y") # 出力形式: ddd MMM DD YYYY HH:MM:SS
  #   kernel_replace_FortiGate50E+=$(echo "-e 's|kernel: \[.*$second_FortiGate50E\..*\]|kernel: \[$date_FortiGate50E]|g' " | tr -d '\n')
  # done <<< "$kernel_log_array_FortiGate50E"
  # echo -e "\n\nsed -i '' $kernel_replace_FortiGate50E$volume_path/ops/$yesterday/archive_FortiGate50E/$yesterday/system.csv" >> "$volume_path/ops/FortiGate50E_UTC_remove_$yesterday.command"

  # system log の Severity 統計を取るためのファイルを作成
  cp "archive_GL-MT3000/$yesterday/system.csv" "archive_GL-MT3000/GL-MT3000_system_$yesterday.csv"
  cp "archive_FortiGate50E/$yesterday/system.csv" "archive_FortiGate50E/FortiGate50E_system_$yesterday.csv"
  sed -i '' -e 's|crit.*"|crit"|g' \
            -e 's|err.*"|err"|g' \
            -e 's|warn.*"|warn"|g' \
            -e 's|notice.*"|notice"|g' \
            -e 's|info.*"|info"|g' \
            -e 's|debug.*"|debug"|g' \
            -e 's/$/,/g' "archive_GL-MT3000/GL-MT3000_system_$yesterday.csv" "archive_FortiGate50E/FortiGate50E_system_$yesterday.csv"

  for h in {0..23}; do
    for m in {0..5}; do
      hour=$(printf "%02d" "$h")
      code=$(
        cat << EOF
"=COUNTIFS(\$A, "">=$year/$month/$day $hour:${m}0:00"", \$A, ""<=$year/$month/$day $hour:${m}9:59"", \$B, ""*crit*"")",\
"=COUNTIFS(\$A, "">=$year/$month/$day $hour:${m}0:00"", \$A, ""<=$year/$month/$day $hour:${m}9:59"", \$B, ""*err*"")",\
"=COUNTIFS(\$A, "">=$year/$month/$day $hour:${m}0:00"", \$A, ""<=$year/$month/$day $hour:${m}9:59"", \$B, ""*warn*"")",\
"=COUNTIFS(\$A, "">=$year/$month/$day $hour:${m}0:00"", \$A, ""<=$year/$month/$day $hour:${m}9:59"", \$B, ""*notice*"")",\
"=COUNTIFS(\$A, "">=$year/$month/$day $hour:${m}0:00"", \$A, ""<=$year/$month/$day $hour:${m}9:59"", \$B, ""*info*"")",\
"=COUNTIFS(\$A, "">=$year/$month/$day $hour:${m}0:00"", \$A, ""<=$year/$month/$day $hour:${m}9:59"", \$B, ""*debug*"")"
EOF
      )
      echo "$code" >> "archive_GL-MT3000/COUNTIFS_$yesterday.csv"
      echo "$code" >> "archive_FortiGate50E/COUNTIFS_$yesterday.csv"
    done
  done

  # archive を圧縮・転送
  command_dir=$(find "$current_dir" -type f -name "attachment_compression.command" 2>/dev/null | awk 'NR == 1' | sed 's/\/attachment_compression.command//g')
  yesterday_slash="${yesterday//-//}" # sed 's|-|/|g' と同義
  echo -e "$yesterday_slash" | "$command_dir/attachment_compression.command"
  "$command_dir/internal_data_sync.command"

  # system.log の時系列ズレ検査
  detect_GL_MT3000=$(awk -F, '
    NR == 1 { next } # ヘッダーをスキップ
    NR == 2 { prev = $1; next }
    $1 < prev { printf "時刻の逆行あり: %d行目 (%s)\n", NR, $1 }
    { prev = $1 }
  ' "archive_GL-MT3000/$yesterday/system.csv")

  if [ ! -z "$detect_GL_MT3000" ]; then
    echo -e "警告: system.csv\n\n$detect_GL_MT3000" > "archive_GL-MT3000/$yesterday/warning.txt"
    echo -e "\033[1;31m$detect_GL_MT3000\033[0m"; echo
  fi

  detect_FortiGate50E=$(awk -F, '
    NR == 1 { next } # ヘッダーをスキップ
    NR == 2 { prev = $1; next }
    $1 < prev { printf "時刻の逆行あり: %d行目 (%s)\n", NR, $1 }
    { prev = $1 }
  ' "archive_FortiGate50E/$yesterday/system.csv")

  if [ ! -z "$detect_FortiGate50E" ]; then
    echo -e "警告: system.csv\n\n$detect_FortiGate50E" > "archive_FortiGate50E/$yesterday/warning.txt"
    echo -e "\033[1;31m$detect_FortiGate50E\033[0m"; echo
  fi

  # luci-staticticsの統計情報をまとめる
  luci_stat_FortiGate50E_array=(
    "archive_FortiGate50E/luci_stat_${yesterday}/br-lan_${yesterday}.csv"
    "archive_FortiGate50E/luci_stat_${yesterday}/br-wan_${yesterday}.csv"
    "archive_FortiGate50E/luci_stat_${yesterday}/tailscale0_${yesterday}.csv"
    "archive_FortiGate50E/luci_stat_${yesterday}/cpu-0_util_${yesterday}.csv"
    "archive_FortiGate50E/luci_stat_${yesterday}/cpu-1_util_${yesterday}.csv"
    "archive_FortiGate50E/luci_stat_${yesterday}/thermal_zone0_${yesterday}.csv"
  )

  luci_stat_FortiGate50E_title_array=(
    "br-lan"
    "br-wan"
    "tailscale0"
    "cpu-0"
    "cpu-1"
    "thermal_zone0"
  )

  luci_stat_GL_MT3000_array=(
    "archive_GL-MT3000/luci_stat_${yesterday}/br-lan_${yesterday}.csv"
    "archive_GL-MT3000/luci_stat_${yesterday}/eth0_${yesterday}.csv"
    "archive_GL-MT3000/luci_stat_${yesterday}/tailscale0_${yesterday}.csv"
    "archive_GL-MT3000/luci_stat_${yesterday}/cpu-0_util_${yesterday}.csv"
    "archive_GL-MT3000/luci_stat_${yesterday}/cpu-1_util_${yesterday}.csv"
    "archive_GL-MT3000/luci_stat_${yesterday}/thermal_zone0_${yesterday}.csv"
  )

  luci_stat_GL_MT3000_title_array=(
    "br-lan"
    "eth0"
    "tailscale0"
    "cpu-0"
    "cpu-1"
    "thermal_zone0"
  )

  luci_stat_FortiGate50E_log="$audit_log_path/@FortiGate50E_log_summary_${yesterday}.csv"
  luci_stat_FortiGate50E_old_log="$audit_log_path/@FortiGate50E_log_summary_${two_days_ago}.csv"

  awk 'END { print $2, $3, $4, $5, $6 }' "archive_FortiGate50E/disk_metrics_$year-$month.csv" \
    | sed -e 's/^.*,\"/Hostname,FortiGate50E\nUptime,\"/g' -e 's/\",.*/\"/g' > "$luci_stat_FortiGate50E_log"
  if grep ".crit" "archive_FortiGate50E/$yesterday/system.csv" >> "$luci_stat_FortiGate50E_log"; then
    :
  else
    echo "Systemlog,critical message not found." >> "$luci_stat_FortiGate50E_log"
  fi

  link_down=$(grep "Network device 'lan1' link is down" "archive_FortiGate50E/$yesterday/system.csv" | awk 'NR==1 { sub(/,".*/, ""); print $1, $2 }')
  if [ -e "$link_down" ]; then
    echo "SystemInfo,Network device 'lan1' link down at $link_down." >> "$luci_stat_FortiGate50E_log"
  else
    echo "SystemInfo,link down message not found." >> "$luci_stat_FortiGate50E_log"
  fi

  echo -e "\n,\nStatistic,Maximum,Minimum,Average" >> "$luci_stat_FortiGate50E_log"

  for i in "${!luci_stat_FortiGate50E_array[@]}"; do # 配列の「値」ではなく「インデックス番号」をループに回す
    luci_stat_file="${luci_stat_FortiGate50E_array[$i]}"
    luci_stat_title="${luci_stat_FortiGate50E_title_array[$i]}"
    max_1=$(awk -F ',' 'BEGIN {max = $3} {if (max < $3) {max = $3; time = $2}} END {print time ": " max}' "$luci_stat_file")
    min_1=$(awk -F ',' 'NR == 1 {min = $3} {if ($3 < min) {min = $3; time = $2}} END {print time ": " min}' "$luci_stat_file")
    max_2=$(awk -F ',' 'BEGIN {max = $4} {if (max < $4) {max = $4; time = $2}} END {print time ": " max}' "$luci_stat_file")
    min_2=$(awk -F ',' 'NR == 1 {min = $4} {if ($4 < min) {min = $4; time = $2}} END {print time ": " min}' "$luci_stat_file")
    avg_1=$(awk -F ',' '{sum += $3; count++} END {printf "%.2f\n", sum/count}' "$luci_stat_file")
    avg_2=$(awk -F ',' '{sum += $4; count++} END {printf "%.2f\n", sum/count}' "$luci_stat_file")
    if [[ "$luci_stat_file" =~ "thermal_zone0" ]]; then
      echo "$luci_stat_title,$max_1,$min_1,$avg_1" >> "$luci_stat_FortiGate50E_log"
    else
      echo "$luci_stat_title,$max_1 / $max_2,$min_1 / $min_2,$avg_1 / $avg_2" >> "$luci_stat_FortiGate50E_log"
    fi
  done

  luci_stat_GL_MT3000_log="$audit_log_path/@GL-MT3000_log_summary_${yesterday}.csv"
  luci_stat_GL_MT3000_old_log="$audit_log_path/@GL-MT3000_log_summary_${two_days_ago}.csv"

  awk 'END { print $2, $3, $4, $5, $6 }' "archive_GL-MT3000/disk_metrics_$year-$month.csv" \
    | sed -e 's/^.*,\"/Hostname,GL-MT3000\nUptime,\"/g' -e 's/\",.*/\"/g' > "$luci_stat_GL_MT3000_log"
  if grep ".crit" "archive_GL-MT3000/$yesterday/system.csv" >> "$luci_stat_GL_MT3000_log"; then
    :
  else
    echo "Systemlog,critical message not found." >> "$luci_stat_GL_MT3000_log"
  fi
  echo -e "\n,\nStatistic,Maximum,Minimum,Average" >> "$luci_stat_GL_MT3000_log"

  for i in "${!luci_stat_GL_MT3000_array[@]}"; do
    luci_stat_file="${luci_stat_GL_MT3000_array[$i]}"
    luci_stat_title="${luci_stat_GL_MT3000_title_array[$i]}"
    max_1=$(awk -F ',' 'BEGIN {max = $3} {if (max < $3) {max = $3; time = $2}} END {print time ": " max}' "$luci_stat_file")
    min_1=$(awk -F ',' 'NR == 1 {min = $3} {if ($3 < min) {min = $3; time = $2}} END {print time ": " min}' "$luci_stat_file")
    max_2=$(awk -F ',' 'BEGIN {max = $4} {if (max < $4) {max = $4; time = $2}} END {print time ": " max}' "$luci_stat_file")
    min_2=$(awk -F ',' 'NR == 1 {min = $4} {if ($4 < min) {min = $4; time = $2}} END {print time ": " min}' "$luci_stat_file")
    avg_1=$(awk -F ',' '{sum += $3; count++} END {printf "%.2f\n", sum/count}' "$luci_stat_file")
    avg_2=$(awk -F ',' '{sum += $4; count++} END {printf "%.2f\n", sum/count}' "$luci_stat_file")
    if [[ "$luci_stat_file" =~ "thermal_zone0" ]]; then
      echo "$luci_stat_title,$max_1,$min_1,$avg_1" >> "$luci_stat_GL_MT3000_log"
    else
      echo "$luci_stat_title,$max_1 / $max_2,$min_1 / $min_2,$avg_1 / $avg_2" >> "$luci_stat_GL_MT3000_log"
    fi
  done

  sed -i '' "s/Hostname,FortiGate50E/\n,\nDate,$two_days_ago/g" "$luci_stat_FortiGate50E_old_log"
  if cat "$luci_stat_FortiGate50E_old_log" >> "$audit_log_path/@_FortiGate50E_log_summary_$year-$month.csv"; then
    rm "$luci_stat_FortiGate50E_old_log"
  fi

  sed -i '' "s/Hostname,GL-MT3000/\n,\nDate,$two_days_ago/g" "$luci_stat_GL_MT3000_old_log"
  if cat "$luci_stat_GL_MT3000_old_log" >> "$audit_log_path/@_GL-MT3000_log_summary_$year-$month.csv"; then
    rm "$luci_stat_GL_MT3000_old_log"
  fi

  # MacTableEntry.csv をベースに Connection Statistics.numbers 用のファイルを作成
  sed -e 's/^.*(): //g' -e 's/"//g' "archive_GL-MT3000/$yesterday/MacTableEntry.csv" | sort -u > "MacTableEntry"
  while IFS= read -r line; do
    echo "$line" >> "archive_GL-MT3000/Connection Statistics.csv"
    grep "MacTableInsertEntry(): $line" "archive_GL-MT3000/$yesterday/MacTableEntry.csv" | sed 's/,\".*//g' > "InsertEntry"
    grep "MacTableDeleteEntry(): $line" "archive_GL-MT3000/$yesterday/MacTableEntry.csv" | sed 's/,\".*//g' > "DeleteEntry"
    paste -d , "InsertEntry" "DeleteEntry" >> "archive_GL-MT3000/Connection Statistics.csv"
  done < "MacTableEntry"

  before_date=$(head -n 1 "archive_GL-MT3000/$yesterday/MacTableEntry.csv" | sed -e 's/ .*$//g' -e 's|/|-|g')
  after_date=$(date -jf '%Y-%m-%d' "$before_date" '+%Y/%m/%d')
  before_date="${before_date//-//}" # sed 's|-|/|g' と同義
  sed -i '' -e 's/,/,〜,/g' -e "s|$before_date|$after_date|g" "archive_GL-MT3000/Connection Statistics.csv"
  rm "InsertEntry" "DeleteEntry" "MacTableEntry"
  mv "archive_GL-MT3000" "archive_FortiGate50E" "$date_dir"

  echo -e "\033[1;32mSUCCESS: archive 配下のファイル整理・転送完了\033[0m"; echo

  echo -e "\033[1;36mINFO: querylog.json をベースに成形済 json ファイルと csv ファイルを作成中...\033[0m"
  mv "querylog_$yesterday.json" querylog.json
  sed -i '' -e "/$today/q" -e "/$today/d" querylog.json
  SetFile -m "$SetFile_today 02:00" querylog.json
  SetFile -d "$SetFile_today 02:00" querylog.json

  # querylog.json を圧縮・転送
  tar -zcf "querylog_$yesterday.json.tar.gz" querylog.json
  SetFile -m "$SetFile_today 02:00" "querylog_$yesterday.json.tar.gz"
  SetFile -d "$SetFile_today 02:00" "querylog_$yesterday.json.tar.gz"
  mv "querylog_$yesterday.json.tar.gz" "$GoogleDrivePath/$year/querylog"

  if mv "querylog.json" "$command_dir"; then
    : # then の中を省略(何もしない)
  else
    echo -e "\033[1;38mquerylog.json の移動処理をスキップします\033[0m"
    echo
  fi

  # unknownDomain.command を移動
  chmod +x "$GoogleDrivePath/unknownDomain_$yesterday.command"
  mv "$GoogleDrivePath/unknownDomain_$yesterday.command" $volume_path/ops/unknown_domain_search 2>/dev/null

  # querylog.json をベースに成形済 json ファイルと csv ファイルを作成
  "$command_dir/convert_querylog_json.command"
  "$command_dir/convert_querylog_csv.command"
  sed -i '' 's/ ステータス: セーフサーチ/\nステータス: セーフサーチ/g' "$command_dir/querylog_$yesterday.csv"
  rm "$command_dir/querylog.json"
  mv "querylog_$yesterday.json" "$github/query_log/$year/$month"
  open "$command_dir/querylog_$yesterday.csv"

  echo -e "\033[1;32mSUCCESS: json ファイルと csv ファイルの作成完了\033[0m"; echo

  # ブロックされた脅威 - 月間レポート用の csv ファイルを作成
  echo -e "\033[1;36mINFO: ブロックされた脅威 - 月間レポート用の csv ファイルを作成中...\033[0m"
  grep -B2 "ブロックされた脅威" "$command_dir/querylog_$yesterday.csv" | sed '/--/d' > "$command_dir/querylog_threat_$yesterday.csv"
  open "$command_dir/querylog_threat_$yesterday.csv"

  # 一日のクエリ統計ファイルを作成
  echo -e "\033[1;36mINFO: querylog_statistics.command を実行中...\033[0m"
  echo -e "querylog_$yesterday.csv" | "$command_dir/querylog_statistics.command" # 複数行の入力をパイプやファイルを使って実行
  echo -e "\033[1;32mSUCCESS: querylog_statistics.command の実行完了\033[0m"; echo
  mv "Querylog Statistics - $yesterday.csv" "$date_dir/archive_GL-MT3000"

  # クライアント毎のクエリログ詳細ファイルを作成
  echo -e "\033[1;36mINFO: querylog_client_details.command を実行中...\033[0m"
  rename 's/querylog_//' "querylog_$yesterday.csv"
  echo -e "$yesterday.csv" | "$command_dir/querylog_client_details.command"
  mv "Querylog Reason Statistics $yesterday - "* "$date_dir/archive_GL-MT3000"
  echo -e "\033[1;32mSUCCESS: querylog_client_details.command の実行完了\033[0m"; echo
  mv "$date_dir" $audit_log_path

  # system log の不要なUTC部分を削除・検知したログ一覧用のログ収集ファイルを作成
  echo -e "\033[1;36mINFO: FortiGate50E_UTC_remove_$yesterday.command を実行中...\033[0m"
  if "$audit_log_path/FortiGate50E_UTC_remove_$yesterday.command"; then
    rm "$audit_log_path/FortiGate50E_UTC_remove_$yesterday.command"
    cat "$audit_log_path/$yesterday/archive_FortiGate50E/$yesterday/system.csv" | awk -F ',"' '{ print "\"" $2 }' >> "$audit_log_path/FortiGate50E_detection_logs_${year}_$month.csv"
    echo -e "\033[1;32mSUCCESS: FortiGate50E_UTC_remove_$yesterday.command の実行完了\033[0m"
  fi
  echo
  echo -e "\033[1;36mINFO: GL-MT3000_UTC_remove_$yesterday.command を実行中...\033[0m"
  if "$audit_log_path/GL-MT3000_UTC_remove_$yesterday.command"; then
    rm "$audit_log_path/GL-MT3000_UTC_remove_$yesterday.command"
    cat "$audit_log_path/$yesterday/archive_GL-MT3000/$yesterday/system.csv" | awk -F ',"' '{ print "\"" $2 }' >> "$audit_log_path/GL-MT3000_detection_logs_${year}_$month.csv"
    echo -e "\033[1;32mSUCCESS: GL-MT3000_UTC_remove_$yesterday.command の実行完了\033[0m"; echo
  fi

  # 月初の処理として system log の「検知したログ一覧」を作成
  if [ "$today" = "$first_date" ]; then
    echo -e "\033[1;36mINFO: system log の「検知したログ一覧」ファイルを作成中...\033[0m"
    echo -e "FortiGate50E_detection_logs_${year}_$month.csv" | "$command_dir/create_detection_syslog.command"
    echo -e "GL-MT3000_detection_logs_${year}_$month.csv" | "$command_dir/create_detection_syslog.command"
    echo -e "\033[1;32mSUCCESS:system log の「検知したログ一覧」ファイルを作成完了\033[0m"; echo
  fi
}

URL="https://drive.google.com/drive/my-drive"
success=$(curl -I $URL 2>/dev/null | head -n 1)
failure=$(curl -I $URL 2>&1 | grep --only-matching "Could not resolve host")

if [ "$success" ]; then
  echo -e "\033[1;32mSUCCESS: $success\033[0m"
  if [ ! -e "$GL_MT3000_zip" ] || [ ! -e "$FortiGate50E_zip" ] || [ ! -e "$querylog_zip" ]; then
    echo -e "\033[1;31mFILE ERROR: Google Drive に tar アーカイブが存在しません。ファイルを再配置して再度実行してください。\033[0m"
    echo
    exit 1
  else
    automated_routine_task
  fi
elif [ "$failure" == "Could not resolve host" ]; then
  echo -e "\033[1;31mNETWORK ERROR: Google Drive にアクセス出来ませんでした。端末が Wi-Fi に接続されているか確認して再度実行してください。\033[0m"
  echo
  exit 1
fi
