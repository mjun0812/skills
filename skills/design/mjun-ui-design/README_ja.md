# mjun-ui-design

[English](README.md)

UIやWebページを作るときのdesign規範と、mjunの好みをまとめる。`SKILL.md`は「いつ当てはまるか」を1行ずつ並べた索引で、agentは当てはまるものを選んで本体を読む。

`disable-model-invocation: true`のskillである。ユーザーが名前で指定したときだけ実行し、実行中のagentが依頼文から自発的に選ぶことはない。

## 使い方

- `/mjun-ui-design このCLIの紹介ページを作って`
- `/mjun-ui-design 設定画面を見やすくして`

Codexでは`$mjun-ui-design`で指定する。

## 内容

| 場所                  | 書いてあること                                                       |
| --------------------- | -------------------------------------------------------------------- |
| `DESIGN.md`           | 白黒のデザインの規範。色、文字、余白、コンポーネント、文言の決まり   |
| `design-preview.html` | 規範の見た目をブラウザで確かめる見本                                 |
| `preferences/`        | mjunの好み。画面に何を置き、どう見せるかの判断を、1つ1ファイルで書く |

## 動作

- 作業の前に索引を読み、当てはまるものの本体を全文読む。
- プロジェクトに独自の`DESIGN.md`があり、内容が食い違う場合は、プロジェクトの`DESIGN.md`に従う。
- 判断に使った規範と好みを、変えた選択と一緒に報告する。

## 規範と好みの変更

- 好みを足すときは、`preferences/`にファイルを1つ作り、`SKILL.md`の索引に当てはまる場面を1行足す。
- 色や寸法を変えるときは、`DESIGN.md`と`design-preview.html`の両方を直す。

## 依存

なし。

## 出典

規範は[shadcn/ui](https://ui.shadcn.com)を参考にした。`design-preview.html`のアイコンは[lucide](https://lucide.dev)(ISC License)と[svgl](https://svgl.app)から取得した。

索引は[SKILL.md](SKILL.md)を参照。
