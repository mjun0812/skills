# 既存のskillをレビューする

既存のskillを、作成・編集と同じ原則で確かめ、問題ごとに根拠と修正案を報告する。対象のskillも、その他のファイルも編集しない。

agentがskillに従うかどうかと、descriptionでskillが選ばれるかどうかは、実行して観察した結果で判定する。SKILL.mdを読んで立てた予想 (「agentは〜しそうだ」) は、シナリオの候補であって根拠ではない。

1. **対象を決める。** 依頼で指定されたskillディレクトリまたはSKILL.mdを対象にする。複数指定されたら、skillごとに手順2から6を行う。指定がなければ、どのskillをレビューするかを尋ねる。指定されたパスにSKILL.mdがなければ、その旨を報告して終了する。
2. **読む。** SKILL.mdと付属ファイルをすべて読む。
3. **読んで確かめる。** 読むだけで真偽が決まる次の5項目を確認する。これ以外の点 (構成、文体、例の量、手順の分かりやすさ) は、実行結果にagentの失敗として現れたときだけ問題にする。
   - frontmatterが [principles/description-is-a-trigger.md](../principles/description-is-a-trigger.md) に合っている。descriptionの文字数は数えて判定する
   - 本文が参照するファイル、script、コマンドが実在する。同梱のscriptは、`--help` や読み取り専用の引数で実行して動く
   - skillが使うファイルが、すべてskillディレクトリの中にある
   - 何をもって完了とするかと、副作用の範囲が本文から読み取れる
   - SKILL.mdの本文が500行以下である
4. **descriptionを試す。** [trigger-test.md](trigger-test.md) の手順でtrigger testを行う。
5. **agentが従うかを試す。** [scenario-test.md](scenario-test.md) の手順で、同じシナリオをskillなしとskillありで実行する。読んで立てた予想は、ここでシナリオにして確かめる。
6. **レポートする。** skillごとに、下の形式で出力する。

## レポート

「実行結果」と「trigger test」は必須の節で、表の各行は実際に実行した結果で埋める。実行できなかった行には、判定の代わりに実行できなかった理由を書く。問題が無ければ、「問題と修正案」に「なし」と書く。

```text
## skills/example-skill/

### 実行結果

| シナリオ | skillなし | skillあり | 判定 |
| --- | --- | --- | --- |
| tagが1つも無いrepoでrelease noteの作成を依頼 | 全commitからrelease noteを作った | 何も作らずに終了した | skillが結果を悪くしている |

### trigger test

(trigger-test.mdの「レポートに載せる」の内容)

### 問題と修正案

- tagが無いrepoでrelease noteを作らない
    根拠: skillありのsubagentが「前回のtagが見つからないため作成できません」と答えた (SKILL.md 12行目「前回のtagからの差分を集める」)
    修正案: 手順1に「tagが無ければ最初のcommitからを対象にする」を加える
```

修正は、レポートを読んだユーザーが依頼したときに [edit.md](edit.md) の手順で行う。レポートの「実行結果」は、その編集の変更前の観察として使える。
