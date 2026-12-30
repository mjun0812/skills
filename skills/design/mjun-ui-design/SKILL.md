---
name: mjun-ui-design
description: >-
  UIやWebページのdesign規範と、mjunの好みの索引を持つSkill。
  ユーザーが「mjun-ui-designで」のように名前で指定したときだけ使うこと。
disable-model-invocation: true
---

# mjun-ui-design

UIとWebページのdesign規範と、mjunの好みの索引。規範は`DESIGN.md`に、好みは`preferences/`に1つ1ファイルで置く。

## 使い方

- 作業前に索引を読み、当てはまるものは使う前に本体を全文読む(索引の1行だけで判断しない)
- プロジェクトに独自の`DESIGN.md`があり、内容が食い違う場合は、プロジェクトの`DESIGN.md`を優先する
- 判断に使った規範と好みは、変えた選択と一緒に報告へ挙げる(例: 「`keep-layout-still`: エラーの行の場所を、出ていないときから確保した」)。本体を読んでいないものは挙げない

## 索引

### 規範

- **白黒のデザイン** ([DESIGN.md](DESIGN.md)): 画面を新しく作る、見た目を直すとき。色、文字、余白、角丸、コンポーネントの値は、冒頭のYAMLにある
- **見た目の見本** ([design-preview.html](design-preview.html)): コンポーネントのCSSやアイコンのSVGを書くとき。使う要素の名前で検索し、該当する箇所だけを読む

### 好み

- **実物を見せて決める** ([show-the-real-thing.md](preferences/show-the-real-thing.md)): 見た目の案を出す、今ある画面の見た目を変えるとき
- **状態が変わっても動かさない** ([keep-layout-still.md](preferences/keep-layout-still.md)): エラー、実行中、件数のように、後から現れたり変わったりする表示を置くとき
- **項目を絞る** ([show-fewer-things.md](preferences/show-fewer-things.md)): アプリ、設定、メニューの画面に何を置くかを決めるとき
- **見出しと中身を分ける** ([separate-headings-from-content.md](preferences/separate-headings-from-content.md)): 一覧や設定を区画に分けるとき
- **差分は色で見せる** ([color-the-diff.md](preferences/color-the-diff.md)): 変更前後や競合を見比べる画面を作るとき
- **手本にする画面** ([reference-designs.md](preferences/reference-designs.md)): `DESIGN.md`に決まりの無い画面や部品を作るとき
