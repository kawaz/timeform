---
title: "多言語展開を前提にした精度の書き方と、Temporal 版の役割"
status: open
category: task
created: 2026-12-02
origin: "自リポ TODO"
---

# 多言語展開を前提にした精度の書き方と、Temporal 版の役割

## 概要

第 1 部 (文法と意味) は多言語展開を前提にした仕様で、ms は TS 実装が JS の使い勝手に合わせて選んだ精度にすぎない。他の言語では ns 程度まで扱える実装が普通にある。ところが第 1 部には ms を前提にした箇所が残っている。

- §0: 内部精度は ms、値は ms の整数
- §4.1: 最後に整数の ms に丸める、絶対値は 2⁵³ − 1 ms まで
- §4.2: 小数秒は ms より下を切り捨てる、範囲の上限 8.64e15 ms
- §5.1: 小数秒は `.fff` まで
- §5.2 / §5.4: 単位の最小が `ms`、ms は 3 桁で埋める、0 は `0ms`
- §3: 期間の単位に `us` / `ns` が無い

これらを「実装の精度」を変数にして書き、TS のコアでは ms と第 2 部で決める形に直すかを議論する。

将来は、言語中立の仕様のリポと、各言語に合わせた実装のリポ (`-{lang}`) に分けるのが本来の形 (kawaz、2026-12-02)。今の名前は POSIX の `struct timespec` と被るので、名前が決まるまでリポは分けない。分ける時にファイルを移すだけで済むよう、第 1 部には特定の実装の精度や型を書かない。

各言語の実装は、その言語で一番使い勝手の良い形をメインに据え、似た使い勝手で別の形 (その言語の標準の日時の型を使う版、`{sec, nsec}` を持つ timespec 版など) も用意する (kawaz、2026-12-02)。JS なら、メインが number の ms、Temporal 版、`{sec, nsec}` の timespec 版。

## パッケージの構成の案 (議論中)

kawaz の案 (2026-12-02): 版ごとにサブパッケージ (`/ms`、`/temporal`、`/timespec`) を作り、パッケージの直下 (`@kawaz/timespec`) は `/ms` を re-export するだけにする。

- 各版は同じ関数名で、型だけが違う (`parseTimestamp` が `/ms` では number、`/temporal` では Instant、`/timespec` では `{sec, nsec}` を返す)。import 元を変えるだけで版を切り替えられる。今の §7 の `parseTimestampTemporal` のような接尾辞は要らなくなる
- 版をまたいで共有するもの (TimespecError、文法、コンテキストの文字列) は内部の共通モジュールに置き、各版から re-export する。TimespecError を 1 つのクラスにしておけば、どの版のエラーも `instanceof` で判定できる
- 直下が re-export する版は、後から変えると破壊的変更になる

## 確定した裁定

- LN-Q1 (2026-12-02): 第 1 部では全実装が満たす最低限の範囲だけを決め、超える範囲は実装が決める (範囲外は out_of_range)。日時は 0001-01-01〜9999-12-31 (UTC)、期間は ±315,576,000,000 秒 (Protocol Buffers の Duration と同じ約 1 万年)。TS のコアは 0000〜275760 年を実装の範囲として持つ。0001 年からにするのは、Python・.NET・Protocol Buffers が年 0 を持たないため
- LN-Q2 の一部 (2026-12-02): 期間の単位に `us` と `ns` を足す。精度より細かい値は §4.1 の丸めに従う。秒より小さい単位に長い形は足さず、よく書かれる別名 (`msec`、`millis`、`milliseconds`、`usec`、`micros`、`microseconds`、`nsec`、`nanos`、`nanoseconds`) は字句として認識して短い形を案内するエラーにする (LN-Q2)
- LN-Q7 (2026-12-02): パースでは `µs` (U+00B5) と `μs` (U+03BC) を `us` と同じに受け付ける。出力と正規化は常に `us`
- LN-Q5 (2026-12-02): 第 1 部で言語中立のエラーの分類 `syntax`、`invalid_datetime`、`out_of_range`、`range_without_anchor`、`invalid_context` を定義し、各言語は自分の形 (TS なら kind) で表す。`invalid_number` は第 2 部だけに置く
- LN-Q6 (2026-12-02): Temporal 版は ns + tz の実装にする。版ごとのサブパッケージ (`/ms`、`/temporal`、将来の `/timespec`) で関数名を揃え、直下は `/ms` を re-export する。`parseTimestampTemporal` のような接尾辞はやめる。Temporal 版の細部 (tz とオフセットの関係、ns での範囲、戻り値の型の細部) は別に詰める
- LN-Q8 (2026-12-02): 実装の精度は 1ms かそれより細かいこと (刻みの形は問わない)。ms の値を含む例とテストケースを全実装で共有するため
- LN-Q3 (2026-12-02): 期間の正規化で 0 は `0s`、負の値は `0s-1h30m` の形にする (精度に依存しない)
- LN-Q4 (2026-12-02): padUnits / padFirstUnit で us と ns は ms と同じく 3 桁で埋める。minUnit に実装の精度より細かい単位を渡したら RangeError

## 第 1 部の書き直しの範囲 (見積もり)

機械的に直せるもの:

- §1 の値の表: 「経過ミリ秒」「ミリ秒数」を「実装の精度の単位の整数」にする
- §4.1 / §4.2 の丸めと切り捨て: 「整数のミリ秒に丸める」「ミリ秒より下を切り捨てる」を「実装の精度に丸める / より下を切り捨てる」にする
- §5.1: `[.fff]` を「実装の精度までの小数秒」にする
- §5.2: TS の型 (`type Unit`、`FormatDurationOptions`) を第 2 部へ移し、第 1 部ではオプションの意味だけを書く
- §5.5: `base` (§6.3 の API) への言及を「アプリケーションの既定のコンテキスト」にする
- JS / ECMAScript / Temporal / `mktime` / Go への言及のうち、比較として挙げているもの (§4.2 の Temporal と同じ順、夏時間の `compatible`) はそのまま残せる

決める必要があるもの:

- 値の範囲: 期間の 2⁵³ − 1 ms は JS の number の都合で、日時の上限 275760 年は JS の Date と Temporal の上限。ns を int64 で持つ実装では期間が約 ±292 年しか持てない。第 1 部では「全実装が満たす最低限の範囲」を決め、上限は実装が決めるか
- 期間の単位: `us` / `ns` (と `µs`) を文法に足すか。足すなら、精度より細かい単位を書いた時の丸め
- 期間の 0 と負の正規化の形: `0ms` / `0ms-1h30m` は ms を前提にした形。最小の単位を何にするか (`0s` か、精度ごとに変えるか)
- padUnits / padFirstUnit の ms の 3 桁: us / ns を入れるなら同じ 3 桁で揃うか
- エラーの種類: `out_of_range` のような TS の kind の名前を第 1 部で使っている。言語中立のエラーの分類として第 1 部で定義する (テストケースの fixture で期待するエラーを書くのにも要る)

## Temporal 版 (§7) の役割

今の §7 は、コアの ms の結果を Temporal の型に包み直すだけで、`Temporal.Instant.fromEpochMilliseconds(p.parseTimestamp(s))` と 1 行で代わりが書ける。Temporal があって初めてできることは次のとおり。

- ns の精度 (小数秒 9 桁、ns の期間、ns の now)
- IANA のタイムゾーン (予約した `tz` キーを ZonedDateTime で実装する。OS と違うタイムゾーンや夏時間を含めた再現)
- 戻り値で ns を落とさない

| 箇所 | ms の包み直し (今) | ns + tz の実装 |
|---|---|---|
| コンテキストの now | Instant を ms に切り捨てる | Instant を ns のまま使う |
| min / max | 文字列 | 文字列 (ns で解決する) |
| offset | 同じ | 同じ |
| tz | 無し (エラー) | 実装する |
| パースの戻り値 | ms を包んだ Instant / Duration | ns の Instant / Duration |
| format | 1ms 未満を捨てて出力する | ns まで出力する |
| 文法 | 同じ | 小数秒 9 桁、`us` / `ns` の単位を入れるか |

IANA のタイムゾーンは `Intl.DateTimeFormat` だけでも実装できることを確かめた ([findings](../findings/2026-12-02-intl-timezone-without-tzdb.md)) が、Intl は表示のための API で、機械的な処理とは別の都合で設計が変わる (オフセットの文字列がロケールで U+2212 になる等) ので、このライブラリの処理には使わない。タイムゾーンは Temporal 版で扱う (kawaz、2026-12-02)。コアは今のとおり、Date による OS のローカル時刻とオフセットだけを扱い、`tz` キーはエラーのままにする。

役割の候補は「ms の包み直し (今)」「ns + tz の実装」「サブパッケージを持たない」の 3 つ。どれにするかによって、Instant を受け付けるか、now を ns で持つか、などの個別の判断が全部変わる。

## TODO

- [x] 第 1 部で精度を変数にした場合に書き直す範囲を見積もる
- [x] 各言語の時刻・期間の型が持つ精度を調べ、docs/research/ に記録する ([調査](../research/2026-12-02-time-types-precision-range.md))
- [x] 「決める必要があるもの」と Temporal 版の役割を裁定待ちに出す (QUESTIONS.md の LN-Q1〜Q6)
- [ ] 裁定に従って第 1 部と §7 を書き直す
