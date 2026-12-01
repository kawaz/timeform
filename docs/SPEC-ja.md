# timespec 仕様

日時・期間・区間を短い文字列で書き、曖昧さなく 1 つの値に解決するための仕様。CLI の引数 (`--since 2h`、`--range 2026-01-01T23:30..27:00`) やログの範囲指定を主な用途とする。

第 1 部 (§0–§5) は言語に依存しない文法と意味、第 2 部 (§6–§7) は TypeScript の API (`@kawaz/timespec`)。未決の論点は [QUESTIONS.md](QUESTIONS.md) に、論点番号 (TS-Qxx) を付けてまとめてある。

# 第 1 部: 文法と意味

## 0. 設計原則

- 書かれた文字列の意味はこの仕様で 1 つに決める。既存の規格の書式を借りる箇所も、意味はこの仕様が定める。
- 期間の単位は長さが一定のものに限る: `w` = 7d、`d` = 24h、`h`、`m`、`s`、`ms`。
- 長さが一定でない暦の単位 `Y` (年)、`M` (月)、`D` (暦日。暦の上の 1 日) は、日付の加減算にだけ使う。期間の単位にはしない。
- タイムゾーン名 (IANA) は扱わない。UTC オフセット (以下、オフセット) を書かない日時は、コンテキストのオフセットを基準に解釈する。コンテキストのオフセットも省略されていれば、OS のタイムゾーンのローカル時刻 (夏時間 (DST) を含む) として解釈する。
- 内部精度は ms。値は整数の ms で表す。

## 1. 値の種類と演算

| 値 | 表現 |
|---|---|
| 日時 | epoch (1970-01-01T00:00:00Z) からの ms |
| 期間 | 符号付きの ms (負の値も取る) |
| 区間 | `[since, until)` の半開区間 (左の端点を since、右の端点を until と呼ぶ)。端点は省略でき、省略した側は無制限 |

- 日時 ± 期間 = 日時
- 日時 − 日時 = 期間
- 期間 ± 期間 = 期間
- 日時 + 日時 は定義しない

解釈の基準として外から与える値を、コンテキストと呼ぶ。コンテキストは次の 3 つからなる。まとめて解釈する入力 (コマンドの引数一式など) には同じコンテキストを使い、その間 now は変えない。

- now: 相対表記の基準にする現在時刻
- オフセット (省略できる): オフセットを書かない日時を解釈する基準
- 定義域 (省略できる): その実行で扱える日時の範囲。区間の解釈にだけ使う (§4.4)。過去のログを検索するアプリケーションなら「now まで」、保存期間が 30 日なら「30 日前から now まで」のように、利用者が指定する区間とは別に、アプリケーションが実行時の条件として決める

## 2. 字句

- 空白を含まない。
- 入力は 256 文字まで。超えたらエラー (小数を 10 進のまま正確に合計するため、極端に長い数値による計算負荷の増大を防ぐ)。
- 英字は大文字・小文字を区別し、仕様で定めた表記だけを受け付ける。`now`、期間の単位、曜日名は小文字。`T`、`Z`、暦の単位 (`Y` / `M` / `D`) は大文字。
- 数字は ASCII の `0`–`9` だけを受け付ける。

## 3. 文法

```
// ===== 期間の式 =====
amount      = term (sign term)*                 // 符号なしで始まる。値は負にもなりうる
term        = (number unit)+                    // 複合項。例: 1h30m
number      = \d+ ("." \d+)?                    // 0 以上の 10 進数
sign        = "+" | "-"
unit        = "weeks" | "week" | "w"
            | "days" | "day" | "d"
            | "hours" | "hour" | "hrs" | "hr" | "h"
            | "minutes" | "minute" | "mins" | "min" | "m"
            | "seconds" | "second" | "secs" | "sec" | "s"
            | "ms"                              // 最長一致。1ms はミリ秒、1mins は分

// ===== 日時の式 =====
point       = anchor point_op*                  // 起点を書いた式
            | offset_expr                       // 起点を省略した式
offset_expr = sign point_term point_op*         // ± で始まる
point_op    = sign point_term utc_offset?       // 加減算 (オフセットは暦の単位の計算に使う)
            | "/" trunc_unit utc_offset?        // 切り捨て (オフセットは切り捨ての計算に使う)
point_term  = (number unit | \d+ cal_unit)+     // 日時に加減算する項。暦の単位 (日付の加減算) を含められる
cal_unit    = "Y" | "M" | "D"                   // 年・月・暦日。数は整数だけ
trunc_unit  = "Y" | "M" | "D" | "h" | "m" | "s" | weekday
weekday     = "sun" | "mon" | "tue" | "wed" | "thu" | "fri" | "sat"
anchor      = "now" | datetime | time_of_day | epoch
epoch       = "@" term                          // epoch + term。単位は必須
datetime    = date ("T" (clock | clock_basic))? utc_offset?
            | date_basic ("T"? clock_basic)? utc_offset?    // 区切りなしの形。T は省略できる (下の注を参照)
time_of_day = hh ":" mi (":" ss ("." frac)?)? utc_offset?    // 時刻のみ。時と分は必須
clock       = hh ":" mi (":" ss ("." frac)?)?               // コロンのある時刻。区切りがあるので桁数は問わない
clock_basic = \d{2} (\d{2} (\d{2} ("." frac)?)?)?            // 区切りなしの形は 2 桁固定
date        = \d+ "-" \d+ "-" \d+                            // 年-月-日。区切りがあるので桁数は問わない
date_basic  = \d{8}                                         // yyyymmdd
hh          = \d+
mi          = \d+
ss          = \d+
frac        = \d+
utc_offset  = "Z" | sign \d{2} ":" \d{2} | sign \d{4}             // +09:00 か +0900

// ===== 区間 =====
range       = endpoint? ".." endpoint?          // ".." だけなら全区間
endpoint    = point | amount
```

- 数字で始まる入力は、次の順に判定する。
  - 先頭が `\d+-\d+-\d+` か `\d{8}T` なら datetime
  - 先頭が `\d+:\d+` なら time_of_day (時と分は必須。`01:` のように分を欠いた形はエラー)
  - 続く数字の並び (小数部を含む) の直後が単位なら amount
  - 続く数字の並びが 8・10・12・14 桁で、直後が単位でなければ、区切りなしの datetime (`yyyymmdd`、`yyyymmddhh`、`yyyymmddhhmm`、`yyyymmddhhmmss`。小数秒は 14 桁の後にだけ付けられる)
  - それ以外はエラー
- 区切り (`-`、`:`、`T`) のある形では、年・月・日・時・分・秒の各欄は 1 桁以上で、桁数の上限はない (`2026-1-5`、`9:5`、`2026-01-01T00:90`)。機械的に連結して組み立てる時に、ゼロ埋めをしなくて済むようにするため。区切りのない形は、桁数で欄を決めるので 2 桁固定。コロンの無い時刻も区切りのない形として扱う (`2026-01-05T0905` は 09:05、`2026-01-05T09` は 09:00、`2026-01-05T9` はエラー)。
- オフセットはコロン付き (`+09:00`) とコロンなし (`+0900`) のどちらでも書ける。日時の区切りの有無とは組み合わせを問わない (`20261201T093345.222+0900`、`2026-12-01T09:33:45+0900`)。時だけの `+09` は書けない。
- 期間と日時の加減算の数値には、必ず単位が要る。単位のない数字だけの並びは、8・10・12・14 桁の日時 (`20260101`、`2026010109`) としてだけ解釈し、それ以外の桁数 (`500`、`2700`) はエラーになる。単位のない数字を ms や秒として読むことはない (epoch は `@1700000000s` のように単位を付けて書く) ので、日時と取り違えない。
- `2026-01-01T10:00-05:00` の `-05:00` は utc_offset、`2026-01-01T10:00-30m` の `-30m` は加減算の項として解釈する。コロンの有無と単位の有無で決まり、曖昧にならない。
- 期間の単位や切り捨ての単位で表記が重なる場合は、最長一致で解釈する (`1ms` はミリ秒、`1mins` は分、`/mon` は月曜、`/m` は分、`/sat` は土曜、`/s` は秒)。
- 演算の直後の `+09:00` / `-08:00` / `Z` は、その演算に使うオフセットとして解釈する (`/M+09:00`、`+1M-08:00`)。演算の項には単位が要るので、単位のない `+09:00` / `+0900` は項にならず、曖昧にならない (`+0900` の直後に単位が続けば項で、`+0900m` は 900 分)。オフセットは直前の演算にだけ掛かり、起点の日時のオフセットにはならない。
- 1 つの項 (term / point_term) の中の単位は、順序も重複も問わない。すべて合計する (`30m1h` = `1h30m`、`1h1h` = 2h)。入力値を機械的に連結して渡す用途を想定している。
- 暦の単位と切り捨ては日時の式の中でだけ書ける。期間の式 (amount) と epoch の項には書けない (期間としての `1M` はエラー)。

## 4. 意味

### 4.1 期間の評価

- 項を左から順に加減算する。途中の値が負になってもよい (`1m-2m+3m` = 2m)。
- 小数を含む式では、「数 + 単位」ごとにも項ごとにも丸めない。10 進のまま正確に合計し、最後に 1 回だけ整数 ms に丸める。丸め方は四捨五入で、0.5 は 0 から遠い方へ丸める (§5.2 の `halfExpand`)。
- 結果の絶対値は 2⁵³ − 1 ms まで。超えたらエラー。
- 単体の期間は負でもよい (`0h-1h` = −1h)。± で始まる文字列は期間ではなく、日時の式になる (§4.2)。

### 4.2 日時の評価

日時の値は、起点から始めて、後ろに続く演算 (加減算と切り捨て) を左から順に適用した値。

| 起点 | 値 |
|---|---|
| `now` | コンテキストの now |
| datetime | 書かれた日時。省略した時・分・秒は 0 で補う。オフセットを省略した場合は、コンテキストのオフセットを基準に解釈する |
| time_of_day | 日付を補った日時。単体では now の日付、区間の端点では §4.3 の規則で補う。日付は、time_of_day にオフセットが書かれていればそのオフセットで、無ければコンテキストのオフセットで見る (`00:00Z` は UTC での今日の 0 時) |
| epoch | 1970-01-01T00:00:00Z + term (term は §4.1 の規則で評価して丸める) |
| 省略 (offset_expr) | 単体では now。区間の端点では §4.3 の規則で決まる |

加減算:

- 期間の単位の部分は、§4.1 の規則で評価して丸めた ms を経過時間として加減算する。切り捨てや暦の単位を挟まずに続く期間の項は、まとめて 1 回だけ丸める。
- 暦の単位の部分は日付の加減算で、時刻は変えない。1 つの項の中では、`Y` と `M` を合わせて月数として加減算し (1Y = 12M)、日の繰り越し (下の「日時の値の検査」の規則) を 1 回だけ行ってから、`D` を暦日として加減算する (`2024-02-29+1Y1M` = `2025-03-29`。ECMAScript の `Temporal.PlainDate.prototype.add` と同じ順)。年・月・日は、コンテキストのオフセット (省略されていればローカル時刻) での値を使う。
- 暦の加減算と切り捨ては、コンテキストのオフセット (省略されていればローカル時刻) での暦で行う。起点にオフセットを書いた日時 (`2026-11-01T18:00Z`) でも同じで、同じ瞬間なら書き方によらず同じ結果になる (ログから写した `…Z` の時刻に `/M` を付ければ、自分のオフセットでの月初になる)。別のオフセットの暦で計算したい場合は、演算の直後にオフセットを書く (`/M-08:00` は -08:00 での月初)。暦の単位を含まない加減算の直後にオフセットを書くとエラー (`+9h` のつもりの書き間違いを防ぐため)。
- 加減算で範囲外になった値は、前後どちらにも繰り上げ・繰り下げる (`2026-01-31+1M` = `2026-02-31` = `2026-03-03`、`2026-03-01-1D` = `2026-02-28`)。下の「日時の値の検査」のうちエラーにする規則 (月の `0` / `13`、日の `0`) は、入力として書かれた値だけに適用され、演算の結果には適用されない。
- 1 つの項に暦の単位と期間の単位が混ざる場合 (`+1M12h`、`-1M12h`) は、暦の単位を先に適用し、続けて期間の単位を同じ符号で適用する。

切り捨て (`/` の後ろの単位):

- 日時を、コンテキストのオフセット (省略されていればローカル時刻) での年・月・日・時・分・秒・ms の値に分け、指定した単位より下の値を最小値にする。`/s` は ms を 0、`/m` は秒以下を 0、`/h` は分以下を 0、`/D` は時刻を 00:00、`/M` は日を 1 日にして時刻を 00:00、`/Y` は 1 月 1 日 00:00 にする。
- 曜日名は、その日を含めて直前のその曜日の 00:00 にする (2026-11-30 は月曜なので、`/mon` は 11/30、`/fri` は 11/27)。
- 今日の 00:00 は `now/D` と書く (`today` のような専用の語は置かない。UTC での今日なら `now/DZ`)。

日時の値の検査:

- この仕様は書かれた形の正しさを検査するためでなく、値を解釈するためのもの。範囲を超えた欄は、`mktime` (C) や Go の `time.Date` と同じく繰り上げて解釈する。
- 年は書かれた数のまま (`26-1-5` は西暦 26 年。2 桁の年から世紀を補うことはしない)。
- 月は 1–12。範囲外 (`0`、`13`) はエラー。月だけは繰り上げない (月の範囲外は書き間違いとして扱う)。
- 日は 1 以上。その月の日数を超えた分は翌月以降に繰り越す (`2026-04-31` = `2026-05-01`、`2026-02-30` = `2026-03-02`、`2026-01-111` = `2026-04-21`)。日の `0` はエラー。
- 時・分・秒は 0 以上。範囲を超えた分は上の欄に繰り上げる (`2026-01-01T26:00` = `2026-01-02T02:00`、`2026-01-01T00:90` = `2026-01-01T01:30`、`26:00` = 明日の 02:00)。秒の 60 も次の分に繰り上げる (`23:59:60` = 翌日の 00:00:00。うるう秒は扱わない)。
- 小数秒は、書かれた値 (0 以上) を `halfExpand` (§5.2) で ms に丸める (`.0005` → `.001`、`59.9995` → 次の秒の `.000`)。epoch より前の負の日時でも、丸めは日時全体の値ではなく、書かれた小数秒に対して行う (日時全体で丸めると、負の値では 0 から遠い方向が過去側になり、書かれた小数秒を丸める方向 (未来側) と逆になるため)。
- utc_offset の時は 00–23、分は 00–59。`-00:00` と `-0000` は `Z` と同じ。
- 日時の値の範囲は ±8.64e15 ms (1970-01-01 から前後 1 億日)。超えたらエラー。

ローカル時刻としての解釈 (コンテキストのオフセットが省略された場合):

- オフセットを書かない日時は、OS のタイムゾーンのローカル時刻 (その地域の時計が示す時刻) として解釈する。オフセットはその日時のものを使う (夏時間かどうかで変わる)。
- 夏時間の開始で存在しない時刻は後ろへずらし (02:30 → 03:30)、夏時間の終了で 2 度ある時刻は早い方を採る。ECMAScript の `Date` や Temporal の `disambiguation: 'compatible'` と同じ扱い。
- 24 時以上の繰り越し、日付の加減算、切り捨ての結果も、ローカル時刻として上と同じ扱いで解釈する (24 時以上は、暦の日付を進めてから、その日のローカル時刻として解釈する)。
- ただし切り捨ての結果が夏時間の終了で 2 度ある時刻になる場合は、切り捨てる前の日時のオフセットを優先する (2 回目の 02:30:45 を `/m` で切り捨てると 2 回目の 02:30:00 になり、1 時間前に戻らない)。そのオフセットでは存在しない場合は早い方を採る。

### 4.3 区間の端点の解決

区間の端点は、単体の日時や期間としては解釈しない。両方の端点を読んでから、もう一方の端点と組にして解決する。同じ `+5h` でも、単体なら now + 5h、`+5h..2026-01-01` の左の端点なら 2026-01-01 + 5h になる。

端点の種類は 4 つ。

| 種類 | 形 | 例 |
|---|---|---|
| Absolute | 起点を書いた日時の式 (point の 1 つ目の形) | `2026-01-01`、`now+2h`、`23:30`、`@0s`、`now/M` |
| Relative | ± で始まる式 (offset_expr)。暦の単位と切り捨てを含められる | `+2h`、`-1h30m`、`-1M`、`-1D/D` |
| ComputedDuration | 符号なしで始まり、± の演算を含む期間 | `1h-2h` (= −1h)、`2h-1h`、`1h+2h` |
| Duration | 符号なしで始まる、演算を含まない期間 (項 1 つ) | `2h`、`1h30m` |

ComputedDuration と Duration は、符号で始まらない (相手の端点からの長さを表す) 点で同じで、違いは演算を含むかどうかだけ。演算を含めば、値の正負によらず ComputedDuration になる。この違いは起点の優先順位 (規則 1) にだけ効く。

解決規則:

1. 起点の優先順位は Absolute > Relative > ComputedDuration > Duration とする。Absolute 以外の各端点は、もう一方の端点が自身より上位の種類であればその解決結果を起点にし、そうでなければ now を起点にする。
2. 同じ種類どうし (Relative..Relative、ComputedDuration..ComputedDuration) は両方 now を起点にする。Duration..Duration はエラー (起点が決まらない)。
3. Absolute は単独で解決する (time_of_day の日付を補う場合だけ、もう一方の端点を参照する。規則 5)。
4. Relative は、起点にその式の演算を左から順に適用する (書いた符号のとおりに足し引きする)。ComputedDuration と Duration は、値の大きさ (絶対値) を、左の端点なら起点から引き、右の端点なら起点に足す。値の正負は向きを決めない。
5. time_of_day の端点の日付: もう一方の端点が time_of_day 以外の Absolute なら、その解決結果の日付を使う。それ以外は now の日付を使う。どちらも、time_of_day にオフセットが書かれていればそのオフセットで、無ければコンテキストのオフセットで日付を見る。
6. 解決した結果 since ≥ until になる区間はエラーにせず、空区間として受け入れる。

### 4.4 定義域

コンテキストに定義域があれば、区間の解決結果は「§4.3 で解決した区間」と「定義域」の共通部分になる。

- 定義域は下端と上端をそれぞれ式で持ち (どちらも省略できる)、`<下端>..<上端>` の区間として §4.3 の規則で解決する。基準はそのコンテキストの now とオフセット。下端 ≥ 上端になる定義域はエラー (コンテキストの作成時に検出する)。
- 指定された区間の省略された端点は、定義域の境界になる。`..` は定義域そのもの。定義域が無ければ全区間。
- 指定された区間の明示された端点が定義域の外にはみ出していれば、定義域の境界まで切り詰める (切り詰めるかどうかは未決。[TS-Q13](QUESTIONS.md))。
- 共通部分が無い場合 (逆転した区間を含む) は空区間。
- 定義域は区間の解釈にだけ使う。単体の日時と期間には影響しない。

### 4.5 解決例

コンテキストのオフセットは `+00:00` とする。表の now はコンテキストの now、「今日」「明日」はその日付。

単体の期間:

| 入力 | 値 |
|---|---|
| `1h30m` | 5400000 |
| `500` | エラー (単位が要る。`500ms` と書く) |
| `5mins` | 300000 |
| `30m1h` | 5400000 (順序は問わない) |
| `1h1h` | 7200000 (重複は合計する) |
| `1m-2m+3m` | 120000 |
| `0h-1h` | −3600000 |
| `0.4ms0.4ms` | 1 (0.8 を 1 回だけ丸める) |
| `0.1ms0.3ms0.3ms0.3ms` | 1 |
| `-1h` | エラー (± で始まる式は日時) |

単体の日時:

| 入力 | 値 |
|---|---|
| `now` | now |
| `-1h` | now − 1h |
| `-1h+30m` | now − 30m |
| `now-1h30m` | now − 90m |
| `-0.5ms` | now − 1ms (期間を −1ms に丸めてから足す) |
| `@1700000000s` | 1700000000000 |
| `2026-01-01T10` | 2026-01-01T10:00:00Z |
| `20260101` | 2026-01-01T00:00:00Z |
| `2026-1-5` | 2026-01-05T00:00:00Z (区切りがあれば 1 桁でよい) |
| `2026-01-111` | 2026-04-21T00:00:00Z (日を繰り越す) |
| `2026-01-01T00:90` | 2026-01-01T01:30:00Z |
| `2026-01-05T0905` | 2026-01-05T09:05:00Z (コロンの無い時刻は 2 桁固定) |
| `2026-01-05T9` | エラー (コロンの無い時刻は 2 桁固定) |
| `9:5` | 今日 09:05 |
| `00:00Z` | UTC での今日の 00:00 (日付も書かれたオフセットで見る) |
| `26-1-5` | 0026-01-05T00:00:00Z (年は書かれた数のまま) |
| `2026010109` | 2026-01-01T09:00:00Z |
| `20260101093345.222+0900` | 2026-01-01T00:33:45.222Z |
| `1764101200` | 1764-10-12T00:00:00Z (10 桁は `yyyymmddhh`。epoch 秒のつもりなら `@1764101200s` と書く) |
| `2700` | エラー (8・10・12・14 桁以外の数字だけの並び) |
| `now/D+9h` | 今日 09:00 |
| `26:00` | 明日 02:00 |
| `5m` | エラー (期間は日時ではない。now 起点なら `-5m` / `+5m`) |

区間:

| 入力 | 端点の種類 | 解決 |
|---|---|---|
| `..` | — | 全区間 |
| `1h..` | Duration.. | [now − 1h, …) |
| `..1h` | ..Duration | (…, now + 1h) |
| `-1h..` | Relative.. | [now − 1h, …) |
| `+1h..` | Relative.. | [now + 1h, …) |
| `1h..now` | Duration..Absolute | [now − 1h, now) |
| `1h..+2h` | Duration..Relative | [now + 1h, now + 2h) |
| `1h..-2h` | Duration..Relative | [now − 3h, now − 2h) |
| `-2h..-1h` | Relative..Relative | [now − 2h, now − 1h) |
| `+1h..-1h` | Relative..Relative | [now + 1h, now − 1h) = 空 |
| `1h..2h` | Duration..Duration | エラー |
| `2026-01-01..1d` | Absolute..Duration | [2026-01-01T00:00, 2026-01-02T00:00) |
| `2026-01-01..+1d` | Absolute..Relative | [2026-01-01T00:00, 2026-01-02T00:00) |
| `-1h..2026-01-02` | Relative..Absolute | [2026-01-01T23:00, 2026-01-02T00:00) |
| `2026-01-01T23:30..27:00` | Absolute..Absolute | [2026-01-01T23:30, 2026-01-02T03:00) |
| `23:00..26:00` | Absolute..Absolute | [今日 23:00, 明日 02:00) |
| `23:00..01:00` | Absolute..Absolute | [今日 23:00, 今日 01:00) = 空 |

演算を含む期間 (ComputedDuration) を端点に置いた場合。`1h-2h` = −1h、`2h-1h` = +1h、`1h+2h` = +3h、`2h-15m` = +1h45m。値の正負によらず、大きさを左の端点なら引き、右の端点なら足す:

| 入力 | 端点の種類 | 解決 |
|---|---|---|
| `2h-15m..` | ComputedDuration.. | [now − 1h45m, …) (`1h45m..` と同じ) |
| `2h-1h..` | ComputedDuration.. | [now − 1h, …) |
| `1h+2h..+2h` | ComputedDuration..Relative | [now − 1h, now + 2h) |
| `1h+2h..now-2h` | ComputedDuration..Absolute | [now − 5h, now − 2h) |
| `1h-2h..` | ComputedDuration.. | [now − 1h, …) |
| `1h-2h..2026-01-02` | ComputedDuration..Absolute | [2026-01-01T23:00, 2026-01-02T00:00) |
| `1h-2h..now+2h` | ComputedDuration..Absolute | [now + 1h, now + 2h) |
| `1h-2h..03:00` | ComputedDuration..Absolute | [今日 02:00, 今日 03:00) |
| `1h-2h..+2h` | ComputedDuration..Relative | [now + 1h, now + 2h) |
| `1h-2h..-2h` | ComputedDuration..Relative | [now − 3h, now − 2h) |
| `1h-2h..2h` | ComputedDuration..Duration | [now − 1h, now + 1h) |
| `1h-2h..2h-3h` | ComputedDuration..ComputedDuration | [now − 1h, now + 1h) (両方 now 起点) |
| `..1h-2h` | ..ComputedDuration | (…, now + 1h) |
| `2026-01-01..1h-2h` | Absolute..ComputedDuration | [2026-01-01T00:00, 2026-01-01T01:00) |
| `2h..1h-2h` | Duration..ComputedDuration | [now − 1h, now + 1h) |

定義域がある場合。定義域の上端を `now` にしたコンテキスト (過去のログの検索):

| 入力 | 解決 |
|---|---|
| `..` | (…, now) |
| `24h..` | [now − 24h, now) |
| `-1d/D..1d` | [昨日 00:00, 今日 00:00) |
| `..+1d` | (…, now) (定義域の上端で切り詰める) |
| `+1d..` | [now + 1d, now) = 空 |

定義域を `30d..now` にしたコンテキスト (保存期間 30 日):

| 入力 | 解決 |
|---|---|
| `..` | [now − 30d, now) |
| `60d..` | [now − 30d, now) |

暦の単位と切り捨て。now = 2026-11-30T15:20:45.5Z (月曜):

| 入力 | 値 |
|---|---|
| `now/s` | 2026-11-30T15:20:45Z |
| `now/m` | 2026-11-30T15:20:00Z |
| `now/h` | 2026-11-30T15:00:00Z |
| `now/D` | 2026-11-30T00:00:00Z (今日の 00:00) |
| `now-1d/D+16h30m` | 2026-11-29T16:30:00Z (昨日の 16:30) |
| `now/M` | 2026-11-01T00:00:00Z (今月 1 日) |
| `now/M+1M-1D` | 2026-11-30T00:00:00Z (今月の末日) |
| `now/Y` | 2026-01-01T00:00:00Z |
| `now/mon` | 2026-11-30T00:00:00Z (当日を含む) |
| `now/fri` | 2026-11-27T00:00:00Z |
| `now/M+6D/fri+7D` | 2026-11-13T00:00:00Z (今月の第 2 金曜) |
| `2026-01-31+1M` | 2026-03-03T00:00:00Z (2/31 を繰り越す) |
| `2026-01-31+1M+1M` | 2026-04-03T00:00:00Z |
| `2026-01-31+2M` | 2026-03-31T00:00:00Z |
| `2026-03-31-1M` | 2026-03-03T00:00:00Z (2/31 を繰り越す) |
| `2026-03-01-1D` | 2026-02-28T00:00:00Z |
| `2024-02-29+1Y` | 2025-03-01T00:00:00Z |
| `2024-02-29+1Y1M` | 2025-03-29T00:00:00Z (Y と M を合わせて 13 か月) |
| `2024-02-29+1Y+1M` | 2025-04-01T00:00:00Z (項ごとに繰り越す) |
| `-1M..` | [2026-10-30T15:20:45.5Z, …) |
| `1M..` | エラー (暦の単位は期間には書けない) |

コンテキストのオフセットが `+09:00` の場合 (演算の直後のオフセット):

| 入力 | 値 |
|---|---|
| `2026-10-31T20:00/M` | 2026-10-01T00:00+09:00 (オフセットを書かないので +09:00 の 10/31 20:00。その月初) |
| `2026-10-31T20:00Z/M` | 2026-11-01T00:00+09:00 (`2026-10-31T20:00Z` は +09:00 では 11/01 05:00。その月初) |
| `2026-10-31T20:00Z/M-08:00` | 2026-10-01T00:00-08:00 (-08:00 では 10/31 12:00。その月初) |
| `2026-10-31T20:00Z/MZ` | 2026-10-01T00:00Z (UTC では 10/31 20:00。その月初) |
| `2026-01-31T20:00Z+1M` | 2026-03-01T05:00+09:00 (+09:00 では 2/1 05:00。その 1 か月後) |
| `2026-01-31T20:00Z+1MZ` | 2026-03-03T20:00Z (UTC では 1/31 20:00。2/31 を繰り越す) |
| `now+9h+09:00` | エラー (暦の単位を含まない加減算にオフセットは書けない) |

夏時間のある地域のローカル時刻として解釈する場合 (コンテキストのオフセットを省略し、OS のタイムゾーンが Europe/Berlin。2026-10-25 に夏時間が終わり、時計が 1 時間戻る):

| 入力 | 値 (ローカル時刻) |
|---|---|
| `2026-10-01+31D` | 2026-11-01 00:00 (暦日で進める) |
| `2026-10-01+31d` | 2026-10-31 23:00 (24 時間 × 31 の経過時間) |
| `2026-10-01+31d/M` | 2026-10-01 00:00 (経過時間で足すと、切り捨てで前月になる) |

## 5. 出力

### 5.1 日時

- RFC 3339 の `YYYY-MM-DDTHH:MM:SS[.fff]±HH:MM` の形で出力する。オフセットが 0 なら `Z` を出力する。
- 小数秒は、精度を落とさない最短の形にする。ms が 0 なら小数部を付けず、それ以外は末尾の 0 を削る (`.5`、`.25`、`.125`)。
- オフセットを指定しなければ、その日時のローカルのオフセットで出力する。

### 5.2 期間

```ts
type Unit = 'w' | 'd' | 'h' | 'm' | 's' | 'ms'
type FormatDurationOptions = {
  maxUnits?: number      // 既定 2
  maxUnit?: Unit         // 既定 'd'
  minUnit?: Unit         // 既定 's'
  digits?: number        // 既定 0。minUnit で打ち切った場合の小数部の桁数
  padUnits?: boolean     // 既定 false。true で 2 つ目以降の単位を 0 埋め (h / m / s は 2 桁、ms は 3 桁)
  padDigits?: boolean    // 既定 false。true で小数部を digits 桁に固定、false は末尾の 0 を削る
  roundingMode?: 'trunc'       // 既定。0 方向 (経過時間向け)
               | 'expand'      // 0 から遠い方向 (残り時間向け)
               | 'halfExpand'  // 四捨五入 (おおまかな表示向け)
               | 'ceil' | 'floor' | 'halfEven'
}
```

出力の手順:

1. 丸める前の値を各単位に分解し、その単位の数が 0 でない最大の単位 (maxUnit を上限とする) から小さい方へ、最大 maxUnits 個の単位を選ぶ (minUnit より小さい単位は使わない)。選んだ最後の単位が打ち切り位置になる。0 でない単位が minUnit 以上に無い場合 (既定の設定で 500ms など) は、minUnit を打ち切り位置にする。
2. 打ち切り位置で丸める。打ち切り位置が minUnit なら、小数部 digits 桁の位置で丸める。丸めは符号付きの値に対して roundingMode で行う。
3. 丸めた後の値に対して手順 1 の単位の選択をやり直し、文字列にする。繰り上がりで最大の単位が 1 つ上がっても、丸めた後の値はその単位ちょうど (60m → 1h、24h → 1d) になるので、選び直しでさらに丸めが起きることはない。

- maxUnits の範囲内にある 0 の単位も出力する (`2h0m5s` を `maxUnits: 2` で出力すると `2h0m`)。
- digits の小数部は、打ち切り位置が minUnit の場合だけ付ける。
- 丸めた値が 0 なら `0` + minUnit (既定の設定で `0s`)。符号は付けない。
- 負の値は先頭に `-` を付ける。これは表示用の形で、期間として解釈し直すとエラーになる (解釈し直せる形が必要な場合は §5.4 の形を使う)。
- 例: `59m59.9s` を既定の設定と `roundingMode: 'expand'` で出力すると `1h0m`。`{maxUnits: 1, maxUnit: 'ms', minUnit: 'ms'}` で 12345678ms を出力すると `12345678ms`。`{maxUnits: 1, maxUnit: 'd', minUnit: 'd', digits: 4}` で 365.2422 日分の ms を出力すると `365.2422d`。

### 5.3 区間

入力時の端点の種別 (日時・期間・省略) を保った区間を、その形のまま出力する: `日時..日時` / `日時..期間` / `期間..日時` / `日時..` / `..日時` / `..`。日時は §5.1、期間は §5.2 の規則で出力する。TypeScript の API では §6 の `TimeRangeRaw` がこの形にあたる。

期間の端点を持つ区間で期間が負の場合はエラーにする。書き出した文字列を解釈し直すと別の区間になるため。例: 期間が −1h・until が X の区間 (本来は [X + 1h, X)) を `-1h..X` と書き出すと、解釈し直す時に `-1h` が Relative として扱われ、[X − 1h, X) になってしまう。

### 5.4 正規化 (文字列 → 文字列)

正規化した文字列を解釈し直すと、元の文字列と同じ値になる (精度を落とさない)。

- 日時: §5.1 の形。相対表記は now を基準に絶対時刻へ解決する。
- 期間: §5.2 の規則を `maxUnits` 無制限、`maxUnit: 'd'`、`minUnit: 'ms'` で適用して出力した文字列。値が負なら先頭に `0ms-` を付けて `0ms-1h30m0s0ms` の形にする (`-1h30m0s0ms` は期間として解釈できないため)。
- 区間: 端点の日時と期間を上の規則で出力したもの。

### 5.5 コンテキストの文字列 (再現のための書き出しと読み込み)

コンテキストは `key=value` を `,` で区切った文字列で書ける。§3 の文法には `,` も `=` も現れないため、区切りが曖昧にならない。引用符も要らない。

```
now=2026-11-30T22:27:32.128Z,max=now,offset=+09:00
```

| key | value | 省略した場合 |
|---|---|---|
| `now` | 日時の式 (§3 の point)。相対式も書け、その場合は実際の現在時刻を基準に解決する (`now=-1d` は「1 日前に実行したことにする」) | 実際の現在時刻 |
| `offset` | `Z`、`±HH:MM`、`±HHMM` のどれか | ローカル時刻として解釈する |
| `min` / `max` | 定義域の下端と上端の式。内部で `<min>..<max>` に繋げて区間として解決する (§4.4) | その側は無制限 |

- キー名 `min` / `max` は暫定 ([TS-Q12](QUESTIONS.md))。
- 未定義のキーと、同じキーの重複はエラーにする (書き間違いを無視すると、意図した再現と異なる結果になるため)。
- 書き出す時は、now をオフセット付きの日時 (§5.1) として出力する。オフセットは、実行時に省略されていてローカル時刻で解釈した場合でも、実際に使ったオフセットに固定して出力する。定義域の式は書かれたまま出力する (now が固定されるので同じ値に解決される)。
- ローカル時刻で解釈していた入力を固定のオフセットで再現すると、夏時間をまたぐ日付では 1 時間ずれることがある。これはタイムゾーン名を扱わないこの仕様の制限である。

同じ解釈結果を再現してコマンドを再実行したい場合は、元の引数をそのままにし、書き出したコンテキストを添えればよい (`TIMESPEC_CONTEXT=<書き出した文字列> <元のコマンド>` や、アプリケーションのオプション `--time-context <書き出した文字列>`)。引数の式を日時に展開せず元のまま使うため、暦の単位や切り捨てを含む式もそのまま再現できる。環境変数の名前は `TIMESPEC_CONTEXT` とする。

# 第 2 部: TypeScript の API

文法と意味 (第 1 部) は文字列だけを定める。number などの文字列以外の入力をどう受け付けるかは、各言語の API が決める。

## 6. `@kawaz/timespec` (コア)

Temporal に依存しない。値はすべて number (整数 ms)。日時と期間の演算には専用の関数を用意せず、number の `+` / `-` をそのまま使う。

```ts
type EpochMs = number      // 日時
type DurationMs = number   // 期間
type Offset = string       // "Z"、"±HH:MM"、"±HHMM" のどれか。コンテキストを作るときに検査する

type ParserContextInit = {
  now?: EpochMs
  offset?: Offset
  min?: string   // 定義域の下端の式 (§4.4、名前は仮)
  max?: string   // 定義域の上端の式
}

type TimeRange = { since: EpochMs | null; until: EpochMs | null }
// 書かれた形を保った区間。Duration の端点がもう一方の端点を起点にした場合だけ、期間のまま持つ
type TimeRangeRaw = TimeRange
                  | { since: EpochMs; duration: DurationMs }   // 日時..期間
                  | { duration: DurationMs; until: EpochMs }   // 期間..日時

type TimeSpec = { timerange: TimeRangeRaw } | { timestamp: EpochMs } | { duration: DurationMs }

class TimespecError extends Error {
  kind: 'syntax'              // 文法に合わない
      | 'invalid_datetime'    // 範囲外の月・日・分・秒・オフセット
      | 'out_of_range'        // 値の範囲を超える
      | 'range_without_anchor'  // Duration..Duration
      | 'invalid_number'      // 引数の number が NaN・Infinity・整数でない
      | 'negative_duration'   // 区間の期間の端点が負 (§5.3)
      | 'invalid_context'     // コンテキストの文字列の誤り、下端 ≥ 上端の定義域
  input: string | number
  index: number               // 入力の中の位置 (UTF-16 の code unit で 0 始まり)
}

type Result<T> =
  | { ok: true;  value: T;         error: undefined }
  | { ok: false; value: undefined; error: TimespecError }
```

エラーの message には、原因と対処法を書く。例: `parseDuration('-1h')` の場合は「期間は符号で始められない。符号で始まる式は日時として解釈される。負の期間は 0h-1h のように書く」。`parseDuration('1M')` の場合は「暦の単位 (Y / M / D) は日付の加減算にだけ使える。期間なら 30d のように長さが一定の単位で書く」。`parseTimestamp('today')` の場合は「today は使えない。今日の 00:00 は now/D と書く」。`parseTimestamp('now+09:00')` の場合は「now は瞬間なので、オフセットを付けても値は変わらない。結果をそのオフセットで表示したい場合は、出力のオフセットを指定する。暦の計算 (+1M、/D など) をそのオフセットで行いたい場合は、その演算の直後に書く (例: now+1M+09:00)」。

### 6.1 パース

```ts
// 作成時に now を確定する (省略時は作成時の現在時刻)。オフセットは省略されたまま持つ
const p = newParserContext(init?: ParserContextInit)
p.now: EpochMs
p.offset: Offset | undefined
p.withNow(now?: EpochMs)            // now だけ差し替えた新しいコンテキスト (省略時は現在時刻)
p.domain: TimeRange                 // 解決した定義域 (定義域が無ければ since / until とも null)

p.parseTimestamp(s: string | EpochMs): EpochMs     / p.parseTimestampSafe(s: string | EpochMs): Result<EpochMs>
p.parseDuration(s: string | DurationMs): DurationMs / p.parseDurationSafe(s: string | DurationMs): Result<DurationMs>
p.parseTimeRange(s): TimeRange                   / p.parseTimeRangeSafe(s): Result<TimeRange>
p.parseTimeRangeRaw(s): TimeRangeRaw             / p.parseTimeRangeRawSafe(s): Result<TimeRangeRaw>
p.parseTimeRangeFromEnds(since?, until?): TimeRange   / p.parseTimeRangeFromEndsSafe(since?, until?): Result<TimeRange>
p.parse(strs: string[]): TimeSpec[]              / p.parseSafe(strs: string[]): Result<TimeSpec[]>
```

- `Safe` の付かない関数は、失敗した場合に TimespecError を throw する。`Safe` 付きの関数は Result を返す。`p.parseDurationSafe(s).value ?? 既定値` のように使える。
- パースの関数名の構成要素は「対象の種類 (例: TimeRange) → 表現の形・戻り値の型 (例: Raw、Temporal) → エラーの通知方法 (Safe)」の順に並べる (例: §7 の `parseTimeRangeRawTemporalSafe`)。
- `parseTimeRangeFromEnds` は、CLI の `--since` / `--until` のように、端点が別々の引数として渡される場合に使う。2 つの文字列を §4.3 の規則で組にして解決する (`a..b` の文字列を組み立てなくてよい)。
- `parseTimestamp` と `parseDuration` (各 Safe 版、後述のショートハンド、§7 の Temporal 版を含む) は number も受け付け、ms としてそのまま値にする。検査するのは、有限の整数であること (NaN・Infinity・小数はエラー。ms 未満を暗黙に切り捨てない) と値の範囲 (§4.1 / §4.2) だけ。それ以外のパースの関数は、文字列だけを受け付ける (`parse` は number だと日時か期間か決まらない)。
- 単位のない数字だけの文字列は、期間としてはエラー (§3。8・10・12・14 桁は日時として解釈される)。単位のない数字を期間として受け付けたいアプリケーションは、単位を決めて補ってから渡す (例: `` parseDuration(/^\d+$/.test(v) ? `${v}ms` : v) ``)。
- `parse` の種類の判定: `..` を含めば区間、± / `now` / `@` / 日付 (datetime。8・10・12・14 桁の数字だけの並びを含む) / 時刻 (time_of_day) で始まれば日時、それ以外は期間。渡した文字列はすべて同じ now で解決する。

- `parseTimeRangeFromEnds` に空文字列を渡すとエラー。端点を省略する場合は `undefined` を渡す。
- 定義域 (§4.4) は `parseTimeRange` / `parseTimeRangeFromEnds` / `parse` が区間として解釈した要素に適用する。`parseTimeRangeRaw` は書かれた形を保つため、定義域を適用しない。

ショートハンド (コンテキストを作らずに呼ぶ):

```ts
parseTimestamp(s, init?) / parseTimestampSafe(s, init?)
parseTimeRange(s, init?) / parseTimeRangeRaw(s, init?) / parseTimeRangeFromEnds(since?, until?, init?) / parse(strs, init?) と各 Safe
parseDuration(s) / parseDurationSafe(s)          // 期間は now にもオフセットにも依存しない
```

- 呼び出すたびに `newParserContext(init)` でコンテキストを作る (init.now を省略すれば、呼び出したときの現在時刻)。

### 6.2 出力と正規化

```ts
formatTimestamp(ts: EpochMs, offset?: Offset): string
formatDuration(d: DurationMs, opts?: FormatDurationOptions): string
formatTimeRange(r: TimeRangeRaw, offset?: Offset, opts?: FormatDurationOptions): string
formatTimeSpec(spec: TimeSpec, opts?: { offset?: Offset; duration?: FormatDurationOptions }): string

normalizeTimestamp(s, init?): string
normalizeDuration(s): string
normalizeTimeRange(s, init?): string
```

- `offset` を省略すると、その日時のローカルのオフセットで出力する (§5.1)。
- `formatTimeSpec` は、期間が負なら §5.4 の形 (`0ms-1h30m0s0ms`) で出力する。その出力を `parse` で再びパースすると、同じ種類・同じ値になる。

### 6.3 コンテキストの文字列

```ts
parseContextString(s: string, base?: ParserContextInit): ParserContextInit   / parseContextStringSafe(…): Result<ParserContextInit>
formatContextString(p: ParserContext): string
readContextEnv(base?: ParserContextInit, env?: Record<string, string | undefined>): ParserContextInit
```

- `parseContextString` は §5.5 の文字列を読み、`base` の内容をキーごとに上書きした値を返す (アプリケーションの既定のコンテキストを `base` に渡す)。上書きの仕方は未決 ([TS-Q15](QUESTIONS.md))。
- `formatContextString` は §5.5 の規則で書き出す。
- `readContextEnv` は環境変数 `TIMESPEC_CONTEXT` を読む。ライブラリが暗黙に環境変数を読むことはせず、読むかどうかはアプリケーションが決める ([TS-Q14](QUESTIONS.md))。シェルで `export` したまま解除し忘れると、以降に実行するすべてのツールが固定の now で動いてしまうためである。

## 7. `@kawaz/timespec/temporal`

コア (`@kawaz/timespec`) のエクスポートをすべて re-export したうえで、Temporal の型を入出力に使う関数と型を追加する。import 元を `@kawaz/timespec` から `@kawaz/timespec/temporal` に変えるだけで、同じ呼び出し方のまま使える。コアだけを使う場合、このモジュールは読み込まれない。Temporal はグローバルの `Temporal` を使う。

```ts
// ParserContextInit.now に Temporal.Instant も渡せる
type ParserContextInit = { offset?: Offset; now?: EpochMs | Temporal.Instant }

type TimeRangeTemporal = { since: Temporal.Instant | null; until: Temporal.Instant | null }
type TimeRangeRawTemporal = TimeRangeTemporal
                          | { since: Temporal.Instant; duration: Temporal.Duration }
                          | { duration: Temporal.Duration; until: Temporal.Instant }

// newParserContext が返すコンテキストに加わるメソッド (各 Safe 版も加わる)
p.parseTimestampTemporal(s: string | EpochMs): Temporal.Instant
p.parseDurationTemporal(s: string | DurationMs): Temporal.Duration    // hours 以下の単位に正規化した値 (d = 24h 固定を守るため)
p.parseTimeRangeTemporal(s): TimeRangeTemporal
p.parseTimeRangeRawTemporal(s): TimeRangeRawTemporal
p.parseTimeRangeFromEndsTemporal(since?, until?): TimeRangeTemporal

// コアと同名で、受け付ける型を広げたもの
formatTimestamp(ts: EpochMs | Temporal.Instant, offset?): string
formatDuration(d: DurationMs | Temporal.Duration, opts?): string
formatTimeRange(r: TimeRangeRaw | TimeRangeRawTemporal, offset?, opts?): string
formatTimeSpec(spec, opts?): string
```

- `Temporal.Duration` を受け取る場合、years / months が 0 でなければエラーにし、weeks は 7 × 24h、days は 24h として扱う (この仕様の `w` = 7d、`d` = 24h と同じ)。1ms 未満 (microseconds / nanoseconds) は `halfExpand` (§5.2) で ms に丸める。
