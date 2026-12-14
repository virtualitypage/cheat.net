#!/bin/bash

read -p "キャプチャファイルの年数・月数・日数を選択 [ 2026 | 2027 ] [ 1..12 ] [ 1..31 ]: " year month start_day

current_dir=$(cd "$(dirname "$0")" && pwd)
end_day=$(date -v1d -v+1m -v-1d -j -f "%Y/%m" "$year/$month" +%d)
for ((d = start_day; d <= end_day; d++)); do
  day=$(printf "%02d\n" "$d")
  server_path="/Volumes/Internal/var/tcpdump/$year-$month"
  main_file="$current_dir/Wireshark_CFP_$year-$month-$day.csv"
  next_date=$(date -v+1d -j -f "%Y/%m/%d" "$year/$month/$day" +%Y-%m-%d)

  capinfos "$server_path/$year-$month-$day.pcap" | awk '
  {
    # 行頭の空白を削除
    sub(/^[ \t]+/, "")
  }
  # ":" で区切られる通常の項目
  /:/ {
    split($0, kv, ": *")
    data[kv[1]] = $0
  }
  # "=" で区切られる項目
  /=/ {
    split($0, kv, " *= *")
    data[kv[1]] = $0
  }
  END {
    print "ファイル\n"
    sub(/File name:           /, "名前,", data["File name"]); print data["File name"]
    sub(/File size:           /, "長さ,", data["File size"]); print data["File size"]
    sub(/SHA256:              /, "ハッシュ(SHA256),", data["SHA256"]); print data["SHA256"]
    sub(/SHA1:                /, "ハッシュ (SHA1),", data["SHA1"]); print data["SHA1"]
    sub(/File type:           /, "形式,", data["File type"]); print data["File type"]
    sub(/File encapsulation:  /, "カプセル化,", data["File encapsulation"]); print data["File encapsulation"]
    sub(/Capture length = /, "スナップショット長,", data["Capture length"]); print data["Capture length"]

    print "\n時間\n"
    sub(/^Earliest packet time:[ \t]+/, "最初のパケット,", data["Earliest packet time"])
    sub(/\..*/, "", data["Earliest packet time"]); print data["Earliest packet time"]
    sub(/^Latest packet time:[ \t]+/, "最後のパケット,", data["Latest packet time"])
    sub(/\..*/, "", data["Latest packet time"]); print data["Latest packet time"]
    s = data["Capture duration"]
    sub(/^Capture duration:[ \t]+/, "", s)
    sub(/[ \t]+seconds$/, "", s)
    s += 0  # 純粋な数値に変換
    h = int(s / 3600);
    m = int((s % 3600) / 60);
    sec = s % 60;
    printf "経過(最初から最後のパケット),%02d:%02d:%02d\n", h, m, sec

    print "\n統計\n"
    sub(/Number of packets = /, "パケット数,", data["Number of packets"]); print data["Number of packets"]
    sub(/^Capture duration:[ \t]+/, "\"時間間隔,秒\",", data["Capture duration"])
    sub(/ seconds$/, "", data["Capture duration"]); print data["Capture duration"]
  }' > "$main_file"

  capinfos -M "$server_path/$year-$month-$day.pcap" | awk '
  {
    # 行頭の空白を削除
    sub(/^[ \t]+/, "")
  }
  # ":" で区切られる通常の項目
  /:/ {
    split($0, kv, ": *")
    data[kv[1]] = $0
  }
  # "=" で区切られる項目
  /=/ {
    split($0, kv, " *= *")
    data[kv[1]] = $0
  }
  END {
    sub(/Average packet rate: /, "平均パケット,", data["Average packet rate"]); print data["Average packet rate"]
    sub(/Average packet size: /, "\"平均パケットサイズ,バイト\",", data["Average packet size"]); print data["Average packet size"]
    sub(/Data size:           /, "バイト数,", data["Data size"]); print data["Data size"]
    sub(/,/, "", data["Data byte rate"]);
    sub(/Data byte rate:      /, "平均バイト数,", data["Data byte rate"]); print data["Data byte rate"]
    sub(/Data bit rate:       /, "平均ビット数,", data["Data bit rate"]); print data["Data bit rate"]
  }' >> "$main_file"
  read -p "Next: $next_date, Press the \"Enter key\" to proceed ..."
done