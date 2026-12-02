---
title: "Temporal 版 (§7) の型と関数の一覧と値の範囲"
status: resolved
category: task
created: 2026-12-02
origin: "自リポ TODO"
close_reason: documented
close_ref: "docs/SPEC-ja.md §7"
---

# Temporal 版 (§7) の型と関数の一覧と値の範囲

## 概要

Temporal 版 (`@kawaz/timespec/temporal`) は、ns の精度とタイムゾーン名を扱う実装で、`/ms` 版と同じ関数名で Temporal の型を返す、と決まっている ([精度の issue](2026-12-02-precision-and-temporal-role.md) の LN-Q6、[タイムゾーン名の issue](2026-12-02-timezone-names.md))。残っている型と関数の一覧、値の範囲の上限を、決まった方向から導いて決める (統括の案。2026-12-02、kawaz から「止まらずに進める」の指示)。

## 統括の案

- 型: `/ms` 版の型の number を Temporal の型に置き換える
  - 日時は `Temporal.Instant`、期間は `Temporal.Duration`
  - `TimeRange` は `{ since: Temporal.Instant | null; until: Temporal.Instant | null }`、`TimeSpec` は同じ形で Temporal の型を持つ
  - `ParserContextInit.now` は `Temporal.Instant`。`offset`・`tz`・`min`・`max` は `/ms` 版と同じ。`timeZoneNames` はタイムゾーン名を扱える版なので持たない
- 関数: `/ms` 版と同じ名前と引数の並び (`newParserContext`、`p.withNow`、`p.parseTimestamp`、`p.parseDuration`、`p.parseTimeRange`、`p.parseTimeRangeFromEnds`、`p.parseTimeSpec`、`p.parse`、各 Safe、ショートハンド、format・normalize・コンテキストの文字列の関数)
- 返す `Temporal.Duration` は、時間以下の単位 (hours〜nanoseconds) に大きい方から分解した値にする。`days` を使わないのは、Temporal では `ZonedDateTime` に `days` を足すと暦日として扱われ、この仕様の `d` (24 時間固定) と意味が変わるため
- format に渡す `Temporal.Duration`: `years`・`months` が 0 でなければ RangeError。`weeks` は 7 × 24 時間、`days` は 24 時間として扱う (この仕様の `w`・`d` と同じ)
- `formatTimestamp` などの出力のオフセットの引数は、オフセットのほかにタイムゾーン名も受け付ける (タイムゾーン名を扱える版なので。その日時の時点のそのタイムゾーンのオフセットで出力する)
- 値の範囲: 日時は `0001-01-01T00:00:00Z` から Temporal の `Instant` の上限 (`275760-09-13T00:00:00Z`) まで。期間は `Temporal.Duration` で表せる範囲 (秒の絶対値が 2⁵³ 未満) で、第 1 部の最低限 (±315,576,000,000 秒) を含む
- `withNow` に範囲外の `Instant` を渡した場合は `out_of_range` (`/ms` 版の `invalid_number` は number の誤りの分類なので、Instant には使わない)
- 小数秒は 9 桁 (ns) まで。それより下は §4.2 の規則で切り捨てる

## 判断を保留するもの

- [解決に使ったオフセットを返す関数](../2026-12-02-explain-offsets-used.md) は、今は §7 に入れない (今すぐ要る用途が無い)。idea のまま残す

## TODO

- [x] §7 に反映する (反映の時に、format の出力のオフセットに知らないタイムゾーン名を渡した場合と、範囲外の Instant を渡した場合は、§6.2 と同じく RangeError とした)
- [ ] 独立の検査を通す
