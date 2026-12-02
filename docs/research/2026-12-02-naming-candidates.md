# 仕様と実装の名前の候補と衝突

調査日: 2026-12-02。今の名前 `timespec` は POSIX の `struct timespec` (秒 + ナノ秒の構造体) と被るので、日時・期間・区間を短い文字列で書き 1 つの値に解決する言語中立の表記に、別の名前を付けたい。名前は仕様のリポ名に加え、`@kawaz/<名前>`、`<名前>-ts`、環境変数 `<NAME>_CONTEXT`、エラーのクラス `<Name>Error` に展開する前提。`timespec` の語は、`{sec, nsec}` で値を持つ版のサブパッケージ名として残す。

## 評価の軸

- 語の意味が、日時・期間・区間のすべてを包むか
- npm の unscoped の名前が使われているか (scoped の `@kawaz/<名前>` は別)
- GitHub の同名リポ (スター数)
- crates.io、PyPI、pkg.go.dev の同名パッケージ
- 既存の概念・規格・用語との意味の衝突
- 長さ (ASCII の文字数) と打ちやすさ、環境変数にした時の読みやすさ

表の「なし」は、確認した検索先で見つからなかったという意味で、将来の取得や商標を保証するものではない。GitHub の「なし」は、リポ名の完全一致で見つからなかったという意味。

## 候補と衝突

| 候補 | 方向 | 意味 | npm | GitHub の目立つ同名 | crates.io | PyPI | Go | 既存の概念との衝突 | 長さ・打ちやすさ | 所感 |
|---|---|---|---|---|---|---|---|---|---|---|
| whenspec | 指定 | when + spec、時点と期間と区間の指定 | なし | なし | なし | なし | なし | 著名な同名の概念は見つからず | 8 字、`WHENSPEC_CONTEXT` | 全種類を包みやすい。when は口語的 |
| chronospec | 指定 | chrono + spec、時間の仕様 | なし | ChronoSpec 2 件 (各 ★0) | なし | なし | なし | chrono は日時分野で一般的な接頭語で、識別しにくい | 10 字、`CHRONOSPEC_CONTEXT` | 仕様名らしいが同名リポあり |
| datespec | 指定 | date + spec、日付の指定 | なし | DateSpec 複数 (各 ★0) | なし | なし | `tomcalendar/pkg/datespec` | Go の `DateSpec` は繰り返しの日付のインターフェース。date は時刻・期間を狭く聞かせる | 8 字、`DATESPEC_CONTEXT` | Go と語が衝突、時刻を包みにくい |
| momentspec | 指定 | moment + spec、瞬間の指定 | なし | なし | なし | なし | なし | Moment.js と連想しやすい。moment は期間・区間より瞬間を示す | 10 字、`MOMENTSPEC_CONTEXT` | 衝突は無いが意味が瞬間に偏る |
| rangespec | 指定 | range + spec、区間の指定 | なし | `mandolyte/rangespec` ★0 | なし | なし | `mandolyte/rangespec` ほか | 既存の同名は整数の範囲 (`1,2,3-9`) の指定 | 9 字、`RANGESPEC_CONTEXT` | 区間には合うが既存の範囲の仕様と衝突 |
| intervalspec | 指定 | interval + spec、区間の指定 | なし | なし | なし | なし | なし | [Temporal SDK の `IntervalSpec`](https://typescript.temporal.io/api/interfaces/client.IntervalSpec) は周期的に一致する時刻の指定 | 12 字、`INTERVALSPEC_CONTEXT` | 名前は空いているが確立した API の語と衝突 |
| epochspec | 指定 | epoch + spec、基準時刻からの時間の指定 | なし | なし | なし | なし | なし | epoch は基準時刻・経過時間を指す一般の語 | 9 字、`EPOCHSPEC_CONTEXT` | 暦日を含む仕様には epoch が狭い |
| timesel | 用途 | time + selection、時間の範囲の選択 | なし | `zxy-hunan/Timesel` ★1 (日時選択の UI) | なし | なし | なし | `TimeSelect` に近く、UI の選択部品を連想 | 7 字、`TIMESEL_CONTEXT` | 短いが選択 UI と紛らわしい |
| datesel | 用途 | date + selection、日付の選択 | なし | なし | なし | なし | なし | `DateSelect` のような UI の語に近い | 7 字、`DATESEL_CONTEXT` | 短いが時刻と期間を拾いにくい |
| rangesel | 用途 | range + selection、範囲の選択 | なし | なし | なし | なし | なし | [PostgreSQL の `rangesel()`](https://doxygen.postgresql.org/rangetypes__selfuncs_8c_source.html) は range 演算子の選択率の推定関数 | 8 字、`RANGESEL_CONTEXT` | DB の語と直接衝突 |
| chronosel | 用途 | chrono + selection、時間の選択 | なし | なし | なし | なし | なし | 同名の著名な概念は見つからず。sel は UI の選択を連想 | 9 字、`CHRONOSEL_CONTEXT` | 区間の選択には合うが、日時の式の側面が薄い |
| windowpick | 用途 | window + pick、時間の窓の選択 | なし | `erjin-zhi/windowpick` ★2 (macOS のウィンドウ切り替え) | なし | なし | なし | window は画面のウィンドウとも読める | 10 字、`WINDOWPICK_CONTEXT` | 日時と期間に意味が届かない |
| timepick | 用途 | time + pick、時刻の選択 | あり (`timepick` 1.0.0) | なし | なし | なし | なし | [TimePick.js](https://www.cssscript.com/intuitive-time-picker-input/) などの UI 部品の名前 | 8 字、`TIMEPICK_CONTEXT` | npm が使用中、ピッカーと混同 |
| timeexpr | 式 | time + expression、日時の式 | なし | なし | なし | なし | `exe-infinity/core/tools/timeexpr` | [nl2time の `TimeExpr`](https://github.com/AndyFooBlah/nl2time) は JSON の時間の式の中間表現 | 8 字、`TIMEEXPR_CONTEXT` | 意味は近いが既存の式表現と重なる |
| dateexpr | 式 | date + expression、日付の式 | なし | `etietz/dateexpr` ★0 (ISO 8601 の計算) | なし | あり (ISO 8601 の期間・日付の計算) | なし | PyPI の同名は日付計算の式 | 8 字、`DATEEXPR_CONTEXT` | 同じ分野の PyPI の名前が使用中 |
| chronoexpr | 式 | chrono + expression、時間の式 | なし | なし | なし | なし | なし | 同名の著名な概念は見つからず。`cronexpr` と見間違えやすい | 10 字、`CHRONOEXPR_CONTEXT` | 種類の広さを表せるが cron と紛らわしい |
| rangeexpr | 式 | range + expression、区間の式 | なし | `ethinx/rangeexpr` ★0 (ホストリストの範囲の展開) | なし | なし | `ethinx/rangeexpr` ほか複数 | ホスト名などの整数の範囲の式 | 9 字、`RANGEEXPR_CONTEXT` | 既存の同名 Go パッケージが複数 |
| whenexpr | 式 | when + expression、時の式 | あり (VS Code 風の when 句の評価) | [`made-in-common/whenexpr`](https://github.com/made-in-common/whenexpr) ★38 | なし | なし | なし | when 句の論理式として使われている | 8 字、`WHENEXPR_CONTEXT` | npm と同名プロジェクトに衝突 |
| momentexpr | 式 | moment + expression、瞬間の式 | なし | なし | なし | なし | なし | 同名の著名な概念は見つからず。moment は瞬間寄り | 10 字、`MOMENTEXPR_CONTEXT` | 式とわかるが期間・区間に届きにくい |
| timora | 造語 | time + 響きの良い接尾 | あり (`timora` 0.0.1) | 同名多数 (最大 ★2、時間管理アプリなど) | なし | あり (音声で時刻を知らせる CLI) | なし | 時間管理・リマインダーの製品名として同名が多い | 6 字、`TIMORA_CONTEXT` | 覚えやすいが npm・PyPI が使用中 |
| temora | 造語 | temporal の語感を短縮 | なし | `Mister-Spike/Temora` ★1 ほか (集中タイマーなど) | なし | なし | なし | [PyPI の `tempora`](https://pypi.org/project/tempora/) (日時ライブラリ) と綴りが近い | 6 字、`TEMORA_CONTEXT` | 短いが小さな同名と似た綴りがある |
| chronlet | 造語 | chrono + let、小さな時間の表記 | なし | なし | なし | なし | なし | 同名の著名な概念は見つからず | 8 字、`CHRONLET_CONTEXT` | 軽い印象で、仕様の厳密さは伝わりにくい |
| timelace | 造語 | time + lace、時間をつなぐ | なし | `pavanchow/timelace` ★0 ほか | なし | なし | なし | 標準の語は見つからず。同名リポは日時と無関係 | 8 字、`TIMELACE_CONTEXT` | 読みやすいが意味が比喩的 |
| datelace | 造語 | date + lace、日付をつなぐ | なし | なし | なし | なし | なし | 同名の著名な概念は見つからず | 8 字、`DATELACE_CONTEXT` | 比喩的で、時刻・期間を示さない |
| whenlet | 造語 | when + let、短い時間の表記 | なし | なし | なし | なし | なし | 同名の著名な概念は見つからず | 7 字、`WHENLET_CONTEXT` | 短いが仕様名より小さなツールを連想 |
| tspan | 既存の語 | time span の略、期間・範囲 | あり (SVG のマークアップ) | [`Kim2091/TSPAN`](https://github.com/Kim2091/TSPAN) ★12、`drom/tspan` ★6 | なし | なし | SVG の `tspan` の Go パッケージ | [SVG の `<tspan>` 要素](https://developer.mozilla.org/en-US/docs/Web/SVG/Reference/Element/tspan) と同じ綴り | 5 字、`TSPAN_CONTEXT` | 短いが標準の要素と衝突 |
| timex | 既存の語 | time + ex、時間の表現 | あり (小さなタイマー) | [`bitwalker/timex`](https://github.com/bitwalker/timex) ★1805 (Elixir の日時ライブラリ) | あり (日時のイベント生成) | あり (日時の式の小さな言語) | なし | [TimeML の TIMEX3](https://www.cs.brandeis.edu/~im5/papers/TimeML.pdf) (時間表現の注釈) | 5 字、`TIMEX_CONTEXT` | 複数のエコシステムで強く衝突 |
| tempex | 既存の語 | temporal + expression の略 | あり (Fowler 流の temporal expression) | `Chris927/tempex` ★2 ほか | なし | なし | なし | [Fowler の temporal expression](https://martinfowler.com/apsupp/recurring.pdf) は繰り返しの予定を判定する式 | 6 字、`TEMPEX_CONTEXT` | 短いが先行する同名の概念と npm の名前あり |

## 衝突が見つからなかった候補

npm・crates.io・PyPI・pkg.go.dev に同名が無く、GitHub の同名リポも見つからず、著名な同名の概念も見つからなかったもの。意味の偏りは上の表を見る。

- 指定: `whenspec`、`momentspec`、`epochspec`
- 用途: `datesel`、`chronosel`
- 式: `chronoexpr`、`momentexpr`
- 造語: `chronlet`、`datelace`、`whenlet`

## 確かめられなかったこと

- 商標、ドメイン、非公開のパッケージやリポ、検索に載らない用途。npm の 404 は公開された情報が無いという意味で、その名前で publish できる保証ではない
- `@kawaz/<候補>` (scoped) と `<候補>-ts` の名前
- GitHub の検索は取得件数の上限と索引の漏れがありうる。概念の欄の「見つからず」は「存在しない」とは違う
- Go は、pkg.go.dev の検索結果のうち、パッケージ名が完全一致するものだけを同名とした

## 調べ方

- npm: `https://registry.npmjs.org/<name>` の HTTP 200 / 404 (28 件すべて)
- crates.io: `https://crates.io/api/v1/crates/<name>`
- PyPI: `https://pypi.org/pypi/<name>/json`
- Go: `https://pkg.go.dev/search?q=<name>&m=package`
- GitHub: リポ名の完全一致の検索と、スター順での再確認

## 2 回目 (時間を表す語根を含むもの)

1 回目の推し `whenspec` は、プログラミングでは `when` が条件分岐の語 (Kotlin の `when`、SQL の `CASE WHEN`、VS Code の when 句) として定着していて、時間の感じが薄いという評価だった。2 回目は、時間を表すことが一目で分かる語根 (time、chrono、tempo、clock など) を含む候補に限って調べた。調べ方と表の読み方は 1 回目と同じ。

| 候補 | 方向 | 意味 | npm | GitHub の目立つ同名 | crates.io | PyPI | Go | 既存の概念との衝突 | 長さ | 所感 |
|---|---|---|---|---|---|---|---|---|---|---|
| timeform | 表記 | 時間の形式 | なし | 同名多数 (★0) | なし | なし | なし | 競馬データの Timeform (登録商標) | 8 字 | 著名なブランドと同じ綴り |
| timegram | 表記 | 時間を記す語形 | なし | `Kramarich0/Timegram` ★2 | なし | あり (時系列予測の文法) | なし | PyPI の同名が時間の分野 | 8 字 | 同名パッケージあり |
| timephrase | 表記 | 時間を表す短い句 | なし | `tmichov/TimePhrase` ★0 | なし | なし | 同名あり | 同名の Go パッケージ | 10 字 | 既存の名前 |
| chronoform | 表記 | chrono + form | なし | 同名複数 (★0) | なし | なし | なし | ChronoForms (Joomla のフォーム製品) | 10 字 | 複数形の製品と紛らわしい |
| tempoform | 表記 | tempo + form | なし | なし | なし | なし | なし | 日時ライブラリ FormKit Tempo と語が近い。tempo は音楽の速さとも読める | 9 字 | 空いているが音楽寄り |
| chronorange | 区間 | 時間の範囲 | なし | `jai2826/chronorange` ★0 | なし | なし | なし | `chrono-range` (日付範囲の解析) が近い | 11 字 | 同じ分野の近い名前あり |
| chronowindow | 区間 | 時間の窓 | なし | なし | なし | なし | なし | 見つからず | 12 字 | 長い。単体の日時には狭い |
| timeband | 区間 | 時間の帯 | なし | `handal95/Timeband` ★6 | なし | なし | 同名複数 | 時系列データの品質の同名 | 8 字 | 既存の名前が多い |
| clockspan | 区間 | 時計で測る時間の幅 | なし | `geransmith/clockspan` ★2 | なし | なし | なし | clock は時刻寄り | 9 字 | 年月や日時を包みにくい |
| temporange | 区間 | tempo + range | なし | なし | なし | なし | なし | tempo は音楽の速さとも読める | 10 字 | 単体の日時には狭い |
| timequery | 問い合わせ | 時間の条件の問い合わせ | なし | `branj/timeQuery` ★4 ほか | なし | あり | なし | 同名の日時操作のリポ | 9 字 | 同名あり |
| chronoquery | 問い合わせ | 時間の問い合わせ | なし | `Bathinanna/ChronoQuery` ★0 | なし | なし | なし | 見つからず | 11 字 | 同名リポあり |
| clockquery | 問い合わせ | 時刻の条件の問い合わせ | なし | なし | なし | なし | なし | clock は時点寄り | 10 字 | 期間の表記全体には狭い |
| tempoquery | 問い合わせ | 時間の条件の問い合わせ | なし | なし | なし | なし | なし | Grafana Tempo (トレース検索) の SDK に `TempoQueryType` | 10 字 | 既存の検索製品と近い |
| timebox | 短い語 | 時間を区切る箱 | あり | `Alt-er/timebox` ★185 ほか | なし | あり | 同名複数 | timeboxing (時間管理の手法) | 7 字 | 競合が強い |
| timekey | 短い語 | 時間を解釈する鍵 | なし | 同名複数 (最大 ★3) | なし | なし | 同名あり | 時間制限付きの鍵などと読める | 7 字 | 意味が見えにくい |
| timepin | 短い語 | 時点をピン留め | なし | 同名複数 (★0) | なし | なし | なし | 見つからず | 7 字 | 期間と区間に合わない |
| chronal | 短い語 | 「時間の」を意味する形容詞 | あり (日時の utility) | `cognitivitydev/Chronal` ★113 | なし | なし | なし | 同名の日時ライブラリ | 7 字 | 既存のパッケージと強く衝突 |
| tempus | 短い語 | ラテン語で「時間」 | あり | `eddyizm/tempus` ★1465 ほか | あり | あり | 同名複数 | 多用途の同名 | 6 字 | 空いていない |
| timecut | 短い語 | 時間を切り出す | あり (映像の録画) | `tungs/timecut` ★656 | なし | なし | なし | 動画の切り出し | 7 字 | 既存の名前が強い |
| chronotation | 表記 | chrono + notation、時間の表記法 | なし | `Vaishu-Goat/Chronotation` ★0 | なし | なし | 未確認 | 見つからず | 12 字 | 意味は「時間の表記法」そのもの。長い (統括が追加で照合) |

衝突が見つからなかった候補: `tempoform`、`chronowindow`、`temporange`、`clockquery` (`tempoquery` は Grafana Tempo に近いので外す)。`chronotation` は同名リポが 1 件 (★0) あるだけ。
