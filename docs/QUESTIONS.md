# 裁定・確認待ち一覧 (ユーザ用)

## 運用規約

<details>
<summary>ゼロコンテキストエージェント向け（本セクションは消さない）</summary>

- 裁定/確認待ち項目を 1項目=1ラベル=1セクション で記載
- ラベル形式: XX-Q1（XX は 2-3 文字、バッチやセッション内で一意、Qn単独の使い回し禁止、長期一意性は不要)
- 依頼形式: 「👺XX-Q1 の裁定お願いします」（参照用途ではラベルに👺を付けない。誤陽性がユーザのハイライト/アラームを汚す）
- チャット提示と同一ターンで本ファイルに記録 + path 指定 commit (push はリリース窓に同乗)
- 裁定が下りたら該当セクションを即削除し、内容は正規の記録先 (DR / issue / journal / close_reason) へ反映。本ファイルは常に「現在待ち」だけを持つ
- 参照は[]()で提示（リポ内は相対、リポ外はフルパス）
- 初版質問/依頼は長文で書かない（ユーザが説明を求めたら本ファイルに説明を追加し、チャットで👺ラベルで再依頼）
- **選択肢・確認項目は `- [ ] a: …` 形式（チェックボックス + ラベル）で書く**。Q / C で記法を分けない。回答は「チェックを付ける」でも「XX-Q1a」と言葉で返すでも通る（複数まとめてチェックし「チェックしたよ」の一言で済ませる運用を想定）
- **選択肢のラベルは半角の英小文字と数字だけ**。a, b, c … と振る。掘り下げる時は、親のラベルにハイフンで子を付け、子は英字と数字を交互に使う（項目 a1 の選択肢は a1-a, a1-b, a1-c。a1-b を掘り下げる時は a1b-1, a1b-2, a1b-3）。α β γ や丸数字など、返事で打ちにくい字は使わない

</details>

## 裁定待ち

### 👺LN-Q2: 秒より小さい単位 (ms / us / ns) の長い形

`us` / `ns` を足すことは確定。今は `ms` にも長い形が無い。秒以上の単位には長い形 (`seconds`、`mins` など) がある。

- [ ] a (推奨): 長い形は足さない。よく書かれる別名 (`msec`、`millis`、`milliseconds`、`usec`、`micros`、`microseconds`、`nsec`、`nanos`、`nanoseconds`) は字句として認識し、短い形を案内するエラーにする
- [ ] b: 長い形を足して、秒以上の単位と対称にする (`milliseconds` / `millisecond`、`microseconds` / `microsecond`、`nanoseconds` / `nanosecond`)

秒より小さい単位を長い形で書く人はまれで、対称性のためだけに長い表記を増やすことになる。a でも雰囲気で書いた人には正しい書き方が返る (`/W` や `today` と同じ方針)。エラーを後から受け付けに変えても既存の入力の意味は変わらないので、必要になったら足せる。

### 👺LN-Q7: マイクロ秒の `µs` / `μs` を受け付けるか

マイクロの記号は U+00B5 (MICRO SIGN) と U+03BC (GREEK SMALL LETTER MU) の 2 通りある。Go の `time.ParseDuration` は両方を受け付ける。

- [ ] a (推奨): パースでは `µs` (U+00B5) と `μs` (U+03BC) の両方を `us` と同じに受け付ける。出力と正規化は常に `us`
- [ ] b: 受け付けない (`us` だけ)

a なら、他のツールの出力 (Go の `Duration.String()` は `µs` を出す) をそのまま貼れる。両方を受け付けるので、字の取り違えも起きない。非 ASCII の字が入るのは期間の単位のここだけになる (UTF-16 で 1 code unit なので、§2 の文字数の数え方と index は変わらない)。

### 👺LN-Q3: 期間の正規化で 0 と負の値に使う単位

[SPEC-ja.md §5.4](SPEC-ja.md)。今は `0ms` と `0ms-1h30m`。ms は TS 実装の精度に由来する。

- [ ] a (推奨): `0s` と `0s-1h30m` にする (精度に依存しない。Go の `Duration.String()` も 0 を `0s` と出す)
- [ ] b: `0ms` のまま (どの実装でも解釈できる)

### 👺LN-Q4: us / ns を出力する時の桁数と、精度より細かい minUnit

[SPEC-ja.md §5.2](SPEC-ja.md)。LN-Q2 で a を選んだ場合に要る。

- [ ] a (推奨): padUnits / padFirstUnit で us と ns は ms と同じく 3 桁で埋める。minUnit に実装の精度より細かい単位 (ms の実装での `'us'` など) を渡したら RangeError
- [ ] b: その他

### 👺LN-Q5: エラーの分類を第 1 部で定義するか

今は TS の `TimespecError` の kind の名前 (`out_of_range` など) を第 1 部でも使っている。テストケースの fixture で期待するエラーを書くにも、言語中立の分類が要る。

- [ ] a (推奨): 第 1 部で `syntax`、`invalid_datetime`、`out_of_range`、`range_without_anchor`、`invalid_context` の 5 つを定義し、各言語はこれを自分の形 (TS なら kind) で表す。`invalid_number` (number の引数の誤り) は API の話なので第 2 部だけに置く
- [ ] b: その他

### 👺LN-Q6: Temporal 版の役割とパッケージの構成

[issue](issue/2026-12-02-precision-and-temporal-role.md)。タイムゾーンは Temporal 版で扱う方針 (Intl は使わない) が決まり、Temporal 版にしか無いものは ns の精度と IANA のタイムゾーンになった。

- [ ] a (推奨): Temporal 版は ns + tz の実装にする。構成は kawaz の案どおり、版ごとのサブパッケージ (`/ms`、`/temporal`、将来の `/timespec`) で関数名を揃え、直下は `/ms` を re-export する。`parseTimestampTemporal` のような接尾辞はやめる
- [ ] b: Temporal 版は今のまま (ms の結果を Temporal の型に包み直す)
- [ ] c: Temporal 版を持たない

a にすると、§7 の型と関数の一覧を全部書き直すことになる。レビューの採用 1 (Temporal.Duration を format に渡した時の二重丸め) と 18 (parseDurationTemporal の値の形) は、ns の実装では起きない・形が変わるので、a ならこの 2 つは取り下げる。

## 確認待ち

(なし)
