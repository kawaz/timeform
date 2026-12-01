# Intl だけで IANA タイムゾーンを扱えるか

調査日: 2026-12-02。tz のデータベースをライブラリに同梱せず、処理系の `Intl` (ICU) が持つ tz のデータだけで、IANA のタイムゾーン名による解釈 (予約した `tz` キー) を number の ms のコアで実装できるかを確かめた。

## 結論

できる。必要な処理は 2 つで、どちらも `Intl.DateTimeFormat` だけで書けた。

- 瞬間 → その瞬間のオフセット: `timeZoneName: 'longOffset'` の `formatToParts` が `GMT+09:18:59` のように秒まで返す
- 壁時計の時刻 → 瞬間: 前後 1 日のオフセットを候補にして逆算する (下のコード)。夏時間で存在しない時刻と 2 度ある時刻は、Temporal の `disambiguation: 'compatible'` と同じ結果になった

## 確かめた結果

node v26.13.1 (ICU 79.1、tz 2026e) と bun (ICU 78.1) の両方で、次の 4 件が Temporal の結果と一致した。

| tz | 壁時計 | 状況 | 結果 (UTC) |
|---|---|---|---|
| Europe/Berlin | 2026-03-29 02:30 | 夏時間の開始で存在しない | 2026-03-29T01:30Z (03:30 CEST へずれる) |
| Europe/Berlin | 2026-10-25 02:30 | 夏時間の終了で 2 度ある | 2026-10-25T00:30Z (早い方) |
| America/Havana | 2026-11-01 00:30 | 01:00 → 00:00 に戻り 2 度ある | 2026-11-01T04:30Z (早い方) |
| Asia/Tokyo | 1880-01-01 00:00 | LMT (+09:18:59) | 1879-12-31T14:41:01Z |

Pacific/Apia は 2011-12-30 が丸ごと存在しない (12-29 23:00 −10:00 の次が 12-31 00:00 +14:00)。Temporal は `2011-12-30T12:00` を `2011-12-31T12:00+14:00` にする。下のコードも同じ値 (2011-12-30T22:00Z = 12-31 12:00 +14:00) になった (node で実行)。

- 不正な tz 名は `Intl.DateTimeFormat` の作成時に `RangeError` になる。`Intl.supportedValuesOf('timeZone')` で一覧も取れる
- オフセットを 10 万回引く時間は node で 135ms、bun で 73ms (`Intl.DateTimeFormat` は tz ごとに 1 つ作って使い回す)

## 気をつけること

- 処理系によって持っている tz のデータが違う。`supportedValuesOf('timeZone')` の数が node で 418、bun で 444 だった。ICU の版も違う (79.1 と 78.1)。同じ `tz` を指定しても、処理系や版によって過去・未来のオフセットが変わりうる。これは Temporal でも同じ (Temporal も処理系の tz のデータを使う)
- 逆算は「オフセットの切り替えは 1 日に 1 回以内」を前提にしている
- `Intl` の tz を持たない、または小さい ICU で作られた処理系 (一部の組み込み向けエンジン) では使えない

## 使ったコード (要点)

```js
function offsetAt(tz, ms) {   // tz ごとの Intl.DateTimeFormat は使い回す
  const name = new Intl.DateTimeFormat('en-US', { timeZone: tz, timeZoneName: 'longOffset', year: 'numeric' })
    .formatToParts(ms).find(p => p.type === 'timeZoneName').value   // "GMT+09:18:59" / "GMT"
  const m = name.match(/^GMT(?:([+-])(\d{2}):(\d{2})(?::(\d{2}))?)?$/)
  if (!m[1]) return 0
  const v = ((+m[2] * 60 + +m[3]) * 60 + +(m[4] ?? 0)) * 1000
  return m[1] === '-' ? -v : v
}
function wallToInstant(tz, y, mo, d, h = 0, mi = 0, s = 0) {
  const wall = Date.UTC(y, mo - 1, d, h, mi, s)
  const cands = new Set([offsetAt(tz, wall - 86400e3), offsetAt(tz, wall + 86400e3)])
  const hits = [...cands].map(o => wall - o).filter(t => offsetAt(tz, t) === wall - t).sort((a, b) => a - b)
  if (hits.length) return hits[0]                 // 2 度ある時刻は早い方
  return wall - offsetAt(tz, wall - 86400e3)      // 存在しない時刻は切り替え前のオフセットで読む (後ろへずれる)
}
```
