# 月・年の加減算で日が存在しなくなるときの挙動

調査日: 2026-12-02。目的は、`2026-01-31 + 1 month` などを既存の言語・ライブラリ・DB・CLI・規格がどう扱うか、一次資料と、この環境で実行できるものの実測を分けて記録すること。ここでは timespec の仕様変更は提案しない。暦・タイムゾーンによる違いを避けるため、実測の起点は年月日だけにし、設定できるものは UTC に固定した。

## 結果の概観

- 調査した加減算 API では**目標月の末日に丸める既定挙動が多数派**。Temporal、java.time、dateutil、chrono、jiff、.NET、Ruby Date、ActiveSupport、Swift Calendar、PostgreSQL、MySQL、Oracle、BSD date、および調べた四つの JS ライブラリがこの系統。Swift は実機確認、Kotlin は日あふれの一次資料・実機が不十分なので集計しない。
- C の `mktime` を使った正規化、JS `Date`、Go、PHP、SQLite の既定、GNU date の単独の相対月演算は**翌月への繰り上げ**。SQLite は `floor` で末日に丸められる。Temporal は既定の `constrain` とエラーにする `reject` を選べる。
- Oracle `ADD_MONTHS` は**起点が月末なら結果も月末**にする特別な規則を明記する。単純な clamp でも一括加算と連続加算は一般に一致しない。繰り上げでも逆演算が元に戻るとは限らない。
- RFC 5545 の RRULE は加減算 API とは異なり、存在しない日の発生回を**無視し、回数にも数えない**。ISO 8601 の確定版本文は確認できず、月末の加算規則をそこに帰属させない。

## 表の読み方

`A` = `2026-01-31 + 1M`、`B` = `2026-03-31 - 1M`、`C` = `2024-02-29 + 1Y`。`D / E / F` はそれぞれ `2026-01-31 + 1M + 1M`、`2026-01-31 + 2M`、`2026-01-31 + 1M - 1M`。表の値は西暦を省略しない `YYYY-MM-DD`。`—` はその対象で未確認、`推` は文書化された一般則から計算した値で実機未確認。`実機` は表の A–F を実行したもの、`資料` は公式仕様・公式説明・公式ソースだけで確認したもの。資料にない結果を他製品の規則から移植しない。`year + month + day` の加算順と月末固定については表の後にもまとめた。

| 対象 | 既定・選べるモード | A / B / C | D / E / F | 確認と一次資料 |
|---|---|---|---|---|
| C `tm_mon` の変更 + `mktime` / POSIX `mktime` | 繰り上げ。暦月加算の API や clamp オプションではなく、範囲外の `struct tm` を正規化 | 2026-03-03 / 2026-03-03 / 2025-03-01 | 2026-04-03 / 2026-03-31 / 2026-02-03（連続呼び出し、実機。資料は一般則） | 実機 C。 [POSIX `mktime`](https://pubs.opengroup.org/onlinepubs/9699919799/functions/mktime.html) |
| JS `Date#setMonth` / `setFullYear`（UTC 実測では `setUTCFullYear`） | 繰り上げ。clamp 選択肢なし | 2026-03-03 / 2026-03-03 / 2025-03-01 | 2026-04-03 / 2026-03-31 / 2026-02-03 | 実機 Node。 [ECMA-262 `setMonth`、`MakeDay`](https://tc39.es/ecma262/multipage/numbers-and-dates.html) |
| ECMAScript `Temporal.PlainDate.add` | clamp (`overflow: 'constrain'`、既定) / `reject` で `RangeError`。繰り上げモードなし | 2026-02-28 / 2026-02-28 / 2025-02-28 | 2026-03-28 / 2026-03-31 / 2026-01-28。A・B・C は `reject` で `RangeError` | 実機 Node。 [Temporal 仕様](https://tc39.es/proposal-temporal/#sec-temporal.plaindate.prototype.add)、[公式 Temporal 文書](https://tc39.es/proposal-temporal/docs/plaindate.html) |
| Java `java.time.LocalDate.plusMonths` / `plusYears` | clamp。月末超過にはエラーを選ぶモードなし（表現範囲外は別） | 2026-02-28推 / 2026-02-28推 / 2025-02-28推 | 2026-03-28推 / 2026-03-31推 / 2026-01-28推 | 資料、Java runtime 不在。[Java `LocalDate`](https://docs.oracle.com/javase/8/docs/api/java/time/LocalDate.html) |
| Python 標準 `datetime.date` / `datetime.timedelta` | 月・年の加算 API が**ない**。`timedelta` は日以下の固定量 | 該当なし | 該当なし | 実機で標準ライブラリ、[Python `datetime`](https://docs.python.org/3/library/datetime.html) |
| Python `dateutil.relativedelta` | clamp。文書は「1 か月を足しても月を越えない」と例示 | 2026-02-28推 / 2026-02-28推 / 2025-02-28推 | 2026-03-28推 / 2026-03-31推 / 2026-01-28推 | 資料、dateutil 未導入。[dateutil `relativedelta`](https://dateutil.readthedocs.io/en/stable/relativedelta.html) |
| Go `time.Time.AddDate` | 繰り上げ（`time.Date` と同じ正規化）。clamp オプションなし | 2026-03-03 / 2026-03-03 / 2025-03-01 | 2026-04-03 / 2026-03-31 / 2026-02-03 | 実機 Go。[Go `AddDate`](https://pkg.go.dev/time#Time.AddDate) |
| Rust `chrono::NaiveDate::checked_add_months` / `checked_sub_months` | clamp。`checked_*` の `None` は表現範囲外の場合で、存在しない目標日を拒否するモードではない | 2026-02-28推 / 2026-02-28推 / 2025-02-28推 | 2026-03-28推 / 2026-03-31推 / 2026-01-28推 | 資料、crate は実機未確認。[chrono `checked_add_months`](https://docs.rs/chrono/latest/chrono/struct.NaiveDate.html#method.checked_add_months) |
| Rust `jiff::civil::Date::checked_add`（`Span`） | clamp。表現範囲外はエラー。日あふれを reject する選択肢は確認できず | 2026-02-28推 / 2026-02-28推 / 2025-02-28推 | 2026-03-28推 / 2026-03-31推 / 2026-01-28推 | 資料、crate は実機未確認。[jiff `Date`](https://docs.rs/jiff/latest/jiff/civil/struct.Date.html) |
| C# / .NET `DateTime.AddMonths`（`AddYears`） | clamp。表現範囲外や months 引数の許容範囲外は例外 | 2026-02-28推 / 2026-02-28推 / 2025-02-28推 | 2026-03-28推 / 2026-03-31推 / 2026-01-28推 | 資料、dotnet 不在。[.NET `AddMonths`](https://learn.microsoft.com/en-us/dotnet/api/system.datetime.addmonths)、[.NET `AddYears`](https://learn.microsoft.com/en-us/dotnet/api/system.datetime.addyears) |
| Ruby `Date#>>` / `Date#<<` | clamp。年は 12 か月単位に換算。選択モードなし | 2026-02-28 / 2026-02-28 / 2025-02-28 | 2026-03-28 / 2026-03-31 / 2026-01-28 | 実機 Ruby。[Ruby `Date`](https://docs.ruby-lang.org/en/master/Date.html) |
| Ruby ActiveSupport `Date#advance` | Ruby `Date#>>` により clamp。**years と months を別々に適用**する | 2026-02-28推 / 2026-02-28推 / 2025-02-28推 | 2026-03-28推 / 2026-03-31推 / 2026-01-28推 | 資料、gem 未導入。[Rails `Date#advance`](https://api.rubyonrails.org/classes/Date.html#method-i-advance)、[公式実装](https://github.com/rails/rails/blob/main/activesupport/lib/active_support/core_ext/date/calculations.rb) |
| PHP `DateTimeImmutable::modify` / `DateTime::modify` | 繰り上げ。末日 clamp モードは確認できず | 2026-03-03 / 2026-03-03 / 2025-03-01 | 2026-04-03 / 2026-03-31 / 2026-02-03 | 実機 PHP。[PHP `DateTime::modify`](https://www.php.net/manual/en/datetime.modify.php)、[`DateTimeImmutable::add` の注意例](https://www.php.net/manual/en/datetimeimmutable.add.php) |
| Swift `Foundation.Calendar.date(byAdding:to:)`（Gregorian） | clamp（実機）。代替の日あふれモードは未確認 | 2026-02-28 / 2026-02-28 / 2025-02-28 | 2026-03-28 / 2026-03-31 / 2026-01-28 | 実機 Swift。[Apple `Calendar.date(byAdding:)`](https://developer.apple.com/documentation/foundation/calendar/date(byadding:value:to:wrappingcomponents:))、[Swift Foundation の実装](https://github.com/swiftlang/swift-foundation/blob/main/Sources/FoundationEssentials/Calendar/Calendar.swift)（日あふれについて公開ページ本文は確認できず） |
| Kotlin `kotlinx-datetime` `LocalDate.plus(DatePeriod)` | **不明**（年月→日という順序は明記、日あふれの規則は確認できず） | — / — / — | — / — / — | 資料、Kotlin 処理系なし。[公式 `plus` 文書](https://kotlinlang.org/api/kotlinx-datetime/kotlinx-datetime/kotlinx.datetime/plus.html)、[共通宣言](https://github.com/Kotlin/kotlinx-datetime/blob/master/core/common/src/LocalDate.kt) |
| PostgreSQL `date + interval '1 month'` | clamp。`date + interval` は `timestamp` を返す。日あふれの切替モードは確認できず | 2026-02-28推 / 2026-02-28推 / 2025-02-28推 | 2026-03-28推 / 2026-03-31推 / 2026-01-28推 | 資料、psql 不在。[PostgreSQL 日時演算](https://www.postgresql.org/docs/current/functions-datetime.html) |
| MySQL `DATE_ADD(..., INTERVAL ... MONTH)` | clamp。月末超過を末日に調整。YEAR の個別例は未実機 | 2026-02-28推 / 2026-02-28推 / 2025-02-28推 | 2026-03-28推 / 2026-03-31推 / 2026-01-28推 | 資料、mysql 不在。[MySQL 日付時刻関数](https://dev.mysql.com/doc/refman/8.4/en/date-and-time-functions.html) |
| SQLite `date(..., '+1 month')` | 繰り上げ（`ceiling` 既定）。直後に `floor` を指定すると clamp、`ceiling` を明示指定可 | 2026-03-03 / 2026-03-03 / 2025-03-01 | 2026-04-03 / 2026-03-31 / 2026-02-03 | 実機 SQLite。[SQLite 日付時刻関数](https://www.sqlite.org/lang_datefunc.html) |
| Oracle `ADD_MONTHS` | **月末固定**: 起点が月末なら結果も目標月末。それ以外でも目標日が存在しなければ clamp。月は `NLS_CALENDAR` で定義 | 2026-02-28推 / 2026-02-28推 / 2025-02-28推 | **2026-03-31推 / 2026-03-31推 / 2026-01-31推** | 資料、Oracle 実機なし。[Oracle `ADD_MONTHS`](https://docs.oracle.com/en/database/oracle/oracle-database/19/sqlrf/ADD_MONTHS.html) |
| GNU `gdate -d`（単独の相対月項） | 繰り上げ。指定した文字列に複数の相対項を並べた結果は逐次呼び出しとは異なる | 2026-03-03 / 2026-03-03 / 2025-03-01 | **2026-03-31 / 2026-03-31 / 2026-01-31**（単一文字列 `+1 month +1 month` 等の実測） | 実機 GNU coreutils 9.12。[GNU 相対日付の説明](https://www.gnu.org/software/coreutils/manual/html_node/Relative-items-in-date-strings.html) |
| BSD/macOS `date -v+1m`（システム標準の date） | clamp。日あふれの切替モードは確認できず | 2026-02-28 / 2026-02-28 / 2025-02-28 | 2026-03-28 / 2026-03-31 / 2026-01-28 | 実機 macOS。[FreeBSD `date(1)` の `-v`](https://man.freebsd.org/cgi/man.cgi?query=date&sektion=1)（macOS の同名コマンドの実測とは区別） |
| moment `add(1, 'month')` | clamp。月設定の公式実装が目標月末を使う | 2026-02-28推 / 2026-02-28推 / 2025-02-28推 | 2026-03-28推 / 2026-03-31推 / 2026-01-28推 | 資料、package 未導入。[moment 文書](https://momentjs.com/docs/#/manipulating/add/)、[公式月設定実装](https://github.com/moment/moment/blob/develop/src/lib/units/month.js) |
| date-fns `addMonths` | clamp。元の日が目標月末を越えたら末日を返す | 2026-02-28推 / 2026-02-28推 / 2025-02-28推 | 2026-03-28推 / 2026-03-31推 / 2026-01-28推 | 資料、package 未導入。[date-fns v4.1.0 実装](https://github.com/date-fns/date-fns/blob/v4.1.0/src/addMonths/index.ts) |
| Luxon `DateTime.plus` | clamp。実装は年・月を変更し、元の日と目標月の末日の小さい方を採用 | 2026-02-28推 / 2026-02-28推 / 2025-02-28推 | 2026-03-28推 / 2026-03-31推 / 2026-01-28推 | 資料、package 未導入。[Luxon `plus`](https://moment.github.io/luxon/api-docs/index.html#datetimeplus)、[公式実装](https://github.com/moment/luxon/blob/master/src/datetime.js) |
| Day.js `add(1, 'month')` | clamp。月設定の実装が目標月の末日と元の日の小さい方を採用 | 2026-02-28推 / 2026-02-28推 / 2025-02-28推 | 2026-03-28推 / 2026-03-31推 / 2026-01-28推 | 資料、package 未導入。[Day.js 公式実装](https://github.com/iamkun/dayjs/blob/dev/src/index.js)（`dev` branch、リリース版未照合） |

表の `推` は個々の日時の公式サンプルではない。一般則に従う通常の西暦（Gregorian/ISO）を前提に算出した比較用の値である。MySQL の YEAR 加算、Rails の年・月混合、Oracle の連続操作など、一次資料の個別例と実機の双方がない場合は、その限界も併記する。GNU date の `D / E / F` は一つの `-d` 文字列に複数項を並べた実測値であり、`gdate` を呼び直して日付を渡す逐次加算とは**同じ操作ではない**。

## 年・月・日の適用順と月末固定

- 年月をまとめて変えてから日を足すことを明記・実装で確認できた対象: Temporal（実機 `2026-01-31 + {months:1,days:1}` = `2026-03-01`）、Go `AddDate`、SQLite の `±YYYY-MM-DD` シフト、PostgreSQL interval（月→日→microseconds）、Kotlin `DatePeriod`（公式文書で「まず年・月、次に日」）、Luxon の実装。年と月を**まとめて一度だけ**調整する場合の例は `2024-02-29 + 1Y + 1M` を一つの操作で与えると `2025-03-29`（Go、JS Date、SQLite、PHP の実測）。ただし Swift `DateComponents(year:1,month:1)` では**`2025-03-28`**になった。これを全製品共通の順序とはしない。
- ActiveSupport `Date#advance` は大きい単位から順に扱い、実装では `years` の `>>`、次に `months` の `>>`、次に日単位を足す。したがって `2024-02-29` に years=1,months=1 を同時指定しても一括 13 か月とは限らない。Swift の `DateComponents(year:1,month:1)` も同時に指定した結果が 13 か月の一括加算や年→月の個別呼び出しと異なった（下の実測）。
- **Oracle の月末固定**は文書で明記される。`2026-02-28` は月末なので `ADD_MONTHS(...,1)` は `2026-03-31`。これに対して Ruby、Swift、Temporal の実測では 2 月末の `2026-02-28 + 1M` は `2026-03-28`。PostgreSQL の説明も「起点が月末か」でなく目標月に同じ日が存在するかで決める。
- 月末固定が**ない**ことはすべての製品で検証したわけではない。表に書いていない対象の end-of-month 専用 API / モードは未確認。SQLite `floor` は対象月の末日への丸めであって、起点が月末のとき常に次の月末にする設定ではない。

## 公式文書が述べる理由・注意

次は設計理由または利用者向けの説明として原文で確認できた箇所。各引用はその前後の条件と同じ段落の文脈で解釈し、加算 API 以外に一般化しない。

> Because the length of a month or year changes from one month or year to the next, ambiguities can arise when shifting a date by months and/or years. For example, what is the date one year after 2024-02-29? Is it 2025-02-28 or 2025-03-01? Or what is the date that is two months after 2023-12-31? Is it 2024-02-29 or 2024-03-02? There is no consensus on how to resolve this ambiguity, so the "ceiling" and "floor" modifiers (14 and 15) are available to let the programmer decide. If the next modifier after a time shift is "ceiling", then any ambiguity in the date is resolved by choosing the later date. The "floor" modifier resolves ambiguities by resolving to the last day of the previous month. The default behavior is "ceiling".
>
> To be effective, "floor" or "ceiling" should immediately follow the modifier that caused the month- or year-scale time shift that "floor" or "ceiling" seeks to adjust. If other modifiers are inserted in between the time shift and the "floor"/"ceiling", then the results are not defined.

出典: [SQLite date and time functions, Modifiers](https://www.sqlite.org/lang_datefunc.html)。理由は「月・年の長さが一定でなく、解釈に合意がない」ため選択肢を設けるという説明で、`floor` を適用する位置にも条件がある。

> When adding an `interval` value to (or subtracting an `interval` value from) a `timestamp` or `timestamp with time zone` value, the months, days, and microseconds fields of the `interval` value are handled in turn. First, a nonzero months field advances or decrements the date of the timestamp by the indicated number of months, keeping the day of month the same unless it would be past the end of the new month, in which case the last day of that month is used. (For example, March 31 plus 1 month becomes April 30, but March 31 plus 2 months becomes May 31.) Then the days field advances or decrements the date of the timestamp by the indicated number of days. In both these steps the local time of day is kept the same. Finally, if there is a nonzero microseconds field, it is added or subtracted literally.

出典: [PostgreSQL date/time functions and operators](https://www.postgresql.org/docs/current/functions-datetime.html)。この段落は `timestamp` / `timestamp with time zone` と interval の演算についての説明。`date + interval` は `timestamp` を返すと同じ資料の演算子表に記載される。末日にする**理由**はこの段落には書かれておらず、規則と適用順の説明である。

> The result of `AddDate` is normalized in the same way that `Date` normalizes its arguments, so, for example, adding one month to October 31 yields December 1, the normalized form for November 31.

出典: [Go `Time.AddDate`](https://pkg.go.dev/time#Time.AddDate)。月加算の結果を `Date` の入力と同じように正規化するという実装上の理由を明示する。

> If date is the last day of the month or if the resulting month has fewer days than the day component of date, then the result is the last day of the resulting month. Otherwise, the result has the same day component as date.

出典: [Oracle `ADD_MONTHS`](https://docs.oracle.com/en/database/oracle/oracle-database/19/sqlrf/ADD_MONTHS.html)。月末固定の**規則**を明記したもの。なぜ月末を維持するかという理由までは説明していない。

[dateutil の `relativedelta` 文書](https://dateutil.readthedocs.io/en/stable/relativedelta.html) は `2003-01-31 + 1 month = 2003-02-28`、`+2 months = 2003-03-31` と示し、「Adding one month will never cross the month boundary.」と説明する。[GNU Coreutils の相対日付文書](https://www.gnu.org/software/coreutils/manual/html_node/Relative-items-in-date-strings.html) は月末に `-1 month` とすると無効日の正規化によって予想外の月になることがあると警告し、前月を得るには毎月存在する 15 日から計算する例を挙げる。これらは動作・注意の説明であり、すべてのライブラリがなぜ clamp / 繰り上げを選んだかという歴史的な根拠ではない。

## 規格（加算 API とは別の意味）

- [RFC 5545 §3.3.10](https://www.rfc-editor.org/rfc/rfc5545#section-3.3.10) の RRULE では、存在しない日（例: 2 月 30 日）または存在しないローカル時刻に当たる発生回は「MUST be ignored and MUST NOT be counted as part of the recurrence set」。したがって月次 `BYMONTHDAY=31` はその日がない月に 30 日や翌月の日を作らない。`BYMONTHDAY` の負値は月末から逆算し、`-1` でその月の末日を指定できる。これは加減算演算子の月末規則ではなく、繰り返しの生成規則。
- ISO 8601 の確定版本文へのアクセスはなく、日付と duration の表記規則を「月末を clamp / 繰り上げる」と読み替える根拠は確認できなかった。**ISO 8601 にいずれかの月加算結果を帰属させることは未検証**。公開されている[作業草案](https://www.loc.gov/standards/datetime/iso-tc154-wg5_n0038_iso_wd_8601-1_2016-02-16.pdf)を確定版の根拠には使っていない。

## 実機確認に使ったコマンドと出力（抜粋）

`A | B | C | D | E | F` の順。Node v26.13.1、Go 1.27.3、Python 3.15.2、Ruby 2.6.10、PHP 8.6.0、SQLite 3.51.0、GNU coreutils 9.12、Swift 6.3.3 を使用。C のプログラムは `$TMPDIR` 配下の一時ディレクトリに作成して `clang` でコンパイルした。以下のコードブロックは出力を採取した主要な呼び出しであり、実行のすべての行を複写したものではない。

```text
node -e 'const d=new Date("2026-01-31T12:00:00Z");d.setUTCMonth(d.getUTCMonth()+1);console.log(d.toISOString().slice(0,10))'
2026-03-03
node -e 'const d=Temporal.PlainDate.from("2026-01-31");console.log(d.add({months:1}).toString(),d.add({months:2}).toString());try{d.add({months:1},{overflow:"reject"})}catch(e){console.log(e.name)}'
2026-02-28 2026-03-31
RangeError

python3 -c 'import importlib.util; print(importlib.util.find_spec("dateutil"))'
None
ruby -rdate -e 'a=Date.new(2026,1,31);p [(a>>1).to_s,((a>>1)>>1).to_s,(a>>2).to_s,((a>>1)<<1).to_s]'
["2026-02-28", "2026-03-28", "2026-03-31", "2026-01-28"]
php -r '$d=new DateTimeImmutable("2026-01-31"); echo $d->modify("+1 month")->format("Y-m-d")," ",$d->modify("+2 months")->format("Y-m-d"),PHP_EOL;'
2026-03-03 2026-03-31
sqlite3 ':memory:' "select date('2026-01-31','+1 month'),date('2026-01-31','+1 month','floor'),date('2024-02-29','+1 year'),date('2024-02-29','+1 year','floor');"
2026-03-03|2026-02-28|2025-03-01|2025-02-28
TZ=UTC0 gdate -d '2026-03-31 1 month ago' '+%F'
2026-03-03
TZ=UTC0 gdate -d '2026-01-31 +1 month +1 month' '+%F'
2026-03-31
TZ=UTC0 gdate -d '2026-01-31 +1 month -1 month' '+%F'
2026-01-31
/bin/date -j -v+1m -f '%Y-%m-%d' '2026-01-31' '+%F'
2026-02-28
```

Go と C の実測プログラムの要点（どちらも `$TMPDIR` にソースを作成、C は `TZ=UTC0` で実行）:

```text
Go: a.AddDate(0,1,0), b.AddDate(0,-1,0), c.AddDate(1,0,0), a.AddDate(0,1,0).AddDate(0,1,0), a.AddDate(0,2,0), a.AddDate(0,1,0).AddDate(0,-1,0)
Go: 2026-03-03 | 2026-03-03 | 2025-03-01 | 2026-04-03 | 2026-03-31 | 2026-02-03
C: struct tm の tm_mon += 1 / -= 1、tm_year += 1、呼び出しごとに mktime(&t)
C: 2026-03-03 | 2026-03-03 | 2025-03-01 | 2026-03-31（+2M）| 2025-03-29（+1Y1M）
```

Swift の `Calendar(identifier: .gregorian)`、`TimeZone(secondsFromGMT: 0)`、`date(byAdding:..., to:...)` を `swift -e` で実行した観測:

```text
2026-01-31 +1M = 2026-02-28
2026-03-31 -1M = 2026-02-28
2024-02-29 +1Y = 2025-02-28
2026-01-31 +1M +1M = 2026-03-28
2026-01-31 +2M = 2026-03-31
2026-01-31 +1M -1M = 2026-01-28
2024-02-29 + DateComponents(year:1, month:1) = 2025-03-28
2024-02-29 + 13M = 2025-03-29
2024-02-29 +1Y +1M（別々の呼び出し）= 2025-03-28
```

注意: `date` という名前は PATH 上で GNU 版を指し、macOS / BSD 版は **`/bin/date`**。GNU 版で `-j` を試すと `invalid option -- 'j'` となったため、以降 `/bin/date` を明示した。

## 確かめられなかったこと

- Java、.NET、Rust chrono / jiff、dateutil、Kotlin、PostgreSQL、MySQL、Oracle、ActiveSupport、moment、date-fns、Luxon、Day.js の**実機結果**。この環境で必要な runtime・DB クライアント・package / gem / crate が使用可能な状態になく、調査のためにインストールしていない。既存の Docker はあるが DB イメージの利用可否は確認しておらず、新規イメージは取得していない。
- Kotlin `LocalDate.plus` の目標日あふれの規則、Apple 公式 API 文書本文による Swift の日あふれの明示規則、ISO 8601 確定版の月加算に関する規定。Kotlin と Swift の「確認できたこと」を混同しない（Swift は **実機で観測**）。
- 各製品に独立した end-of-month-preserving オプションが**存在しない**ことの網羅的な確認、RFC 5545 の RRULE を各カレンダー実装が正しく適用するか、Day.js `dev` branch と各リリース版の同一性。
- GNU date の複数相対項の内部適用順と個別呼び出しとの差の一般則。観測した `D/E/F` の差を資料で検証していないため、その実測値を他の入力へ一般化しない。MySQL YEAR と Oracle 連続加算などの表の「推」の個別値も実機未確認。
