# 最小の差分にする (`laziness-protocol.md`)

問題を解く最小の差分にする。同じ判断を複数箇所に書かず、1箇所で決めて結果を渡す。

## 基準

- 依頼とAcceptance Criteriaが求めない機能、設定項目、拡張点を足さない
- 同じ条件や定数を2箇所以上で判定しているなら、1箇所で決めて値やflagで渡す
- 差分にAcceptance Criteriaへ対応しない変更を混ぜない

## 例外

最小の差分が既存設計の歪みを広げる場合は、[前提から設計し直す](redesign-from-first-principles.md)を優先する。
