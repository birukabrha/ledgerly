# CBE (Commercial Bank of Ethiopia) and CBE Birr SMS notification formats

Research date: 2026-12-17. Personal data replaced with placeholders (<NAME>, <ACCOUNT_MASKED>, <TXN_ID>, <RECEIPT_TOKEN>, <PHONE>). Spacing, punctuation, capitalization and typos ("transfered", "Reciept", "mbreciept", "ቁጠር") are kept as in the source. Amounts are the source's own (they are not identifying).

Confidence labels:
- **real SMS (quoted)**: someone quotes a message they received
- **test fixture (realistic)**: string in an open-source parser's unit tests whose layout matches the real format (typos, double spaces, feedback links), with placeholder names
- **test fixture (likely synthetic)**: test string that looks invented by the developer (does not match the known real layout)
- **reconstructed from regex**: wording inferred only from a regex in a production parser

Main sources:
- justKiduss/expense-tracker `lib/sms-parser/parser.test.ts` (repo created 2026-10-04, last push 2026-11-08) — the richest set of realistic CBE fixtures. https://github.com/justKiduss/expense-tracker/blob/main/lib/sms-parser/parser.test.ts
- detached-space/totals `app/assets/sms_patterns.json` on default branch `playstore-version` (repo 2025-02 → 2026-10) — a production Flutter app with many CBE and CBE Birr regexes (English, Amharic, Afaan Oromo). https://github.com/detached-space/totals/blob/playstore-version/app/assets/sms_patterns.json
- samuelmitiku393/Quatari `CbeParserTest.kt` (2026-10). https://github.com/samuelmitiku393/Quatari/blob/main/app/src/test/java/com/quatari/app/domain/parser/CbeParserTest.kt
- TheWadeh/verifyetb-open `SmsParserPipelineTest.kt` (2026-11). https://github.com/TheWadeh/verifyetb-open/blob/main/app/src/test/java/com/verifyetb/app/parser/SmsParserPipelineTest.kt
- chapimenge3/Muday `cbe_sms_parser.dart` (2025-01). https://github.com/chapimenge3/Muday/blob/main/lib/src/services/sms/cbe_sms_parser.dart
- kevofar/Expensians `SmsReceiver.kt`. https://github.com/kevofar/Expensians/blob/main/app/src/main/java/com/example/expensians/SmsReceiver.kt
- musabj1917-oss/IncomeTracker `SmsParsers.kt`. https://github.com/musabj1917-oss/IncomeTracker/blob/main/app/src/main/java/com/hayat/incometracker/SmsParsers.kt

## CBE bank account: exact English wording per transaction type

### Takeaway
CBE bank SMS (sender `CBE`) are English only. They come in two families. (A) The older and still-seen "Dear <NAME> your Account 1****1234 has been debited/credited with ETB … Your Current Balance is ETB … Thank you for Banking with CBE!" family, with receipt link `https://apps.cbe.com.et:100/BranchReceipt/FT…&<8 digits>` or `…?id=FT…`. (B) A newer 2026 mobile-banking family: "You have successfully transferred ETB… from account 1**1234 to account 1**5678 (<NAME>). Service charge … Disaster Recovery(5%) … Your current balance is ETB…. Thanks for Banking with CBE. https://mbreciept.cbe.com.et/v2-<token>". Fees show as Service charge + VAT(15%) + (since about 2025-26) a 5% "Disaster Recovery"/"Disaster Fund" levy.

### Cited Findings

**Family B: newer mobile-banking (CBE Mobile / app) messages, "Thanks for Banking with CBE." + mbreciept link**

1. Debit, transfer to another CBE account (mobile banking). EN. test fixture (realistic, with a real-looking token), 2026-10:
   `Dear  <NAME> You have successfully transferred ETB400.00 from account 1**<ACCT4> to account 1**<ACCT4> (<NAME>). Service charge of ETB 0.50 and VAT(15%) of ETB0.08 and Disaster Recovery(5%) of 0.03 with total of ETB400.61 .Your current balance is ETB49,700.84. Thanks for Banking with CBE. https://mbreciept.cbe.com.et/v2-<RECEIPT_TOKEN>`
   — [Quatari CbeParserTest](https://github.com/samuelmitiku393/Quatari/blob/main/app/src/test/java/com/quatari/app/domain/parser/CbeParserTest.kt). The same layout, plus a trailing feedback link, is in justKiduss:
   `Dear  Test User You have successfully transferred ETB100.00 from account 1**0002 to account 1**0003 (Person F). Service charge of ETB 0.50 and VAT(15%) of ETB0.08 and Disaster Recovery(5%) of 0.03 with total of ETB100.61 .Your current balance is ETB20.43. Thanks for Banking with CBE. https://mbreciept.cbe.com.et/v2-<RECEIPT_TOKEN>  for feedback: https://forms.gle/<ID>`
   — [justKiduss parser.test.ts](https://github.com/justKiduss/expense-tracker/blob/main/lib/sms-parser/parser.test.ts). Note the double space after "Dear", no space in "ETB400.00", "of 0.03" with no ETB, " .Your" (space before period), and two spaces before "for feedback:".
2. Debit, generic "debit transaction" (used for payments, transfers to other banks or wallets; the tx type is not named). EN. test fixture (realistic):
   `Dear Test User A debit transaction of ETB 998.99. has occurred on your account 1****0002. Service charge of ETB 0.50 and VAT(15%) of ETB0.08 and Disaster Recovery(5%) of 0.03 with total of ETB999.60 .Your current balance is ETB308.41. Thanks for Banking with CBE. https://mbreciept.cbe.com.et/v2-<RECEIPT_TOKEN>  for feedback: https://forms.gle/<ID>`
   Variant with a malformed amount: `A debit transaction of ETB 100.0. has occurred on your account 1****0002. Service charge of ETB 10.00 and VAT(15%) of ETB1.50 and Disaster Recovery(5%) of 0.50 with total of ETB112.00 .` — [justKiduss](https://github.com/justKiduss/expense-tracker/blob/main/lib/sms-parser/parser.test.ts). totals has a matching production regex, "CBE Debit Transaction with Disaster Recovery Fee (Dear Customer)": `A\s+debit\s+transaction\s+of\s+ETB\s*(?<amount>…)\s*\.?\s*has\s+occurred\s+on\s+your\s+account\s+(?<account>[\dXx*]+)…Service\s+charge\s+of\s+ETB…and\s+VAT\(15%\)\s+of\s+(?:ETB\s*)?…and\s+Disaster\s+Recovery\(5%\)\s+of\s+(?:ETB\s*)?…with\s+total\s+of\s+ETB…Your\s+current\s+balance\s+is\s+ETB…https?://[^\s/]+/(?<reference>…)`. Its description says "Dear Customer", so the greeting can be "Dear Customer" — [totals sms_patterns.json](https://github.com/detached-space/totals/blob/playstore-version/app/assets/sms_patterns.json).
3. Credit, incoming transfer from another CBE account (mobile banking). EN. test fixture (realistic):
   `Dear Test User You have received ETB 150.00 from account 1**0001 (Person E) to your account 1**0002. Your current balance is ETB221.46. Thanks for Banking with CBE. https://mbreciept.cbe.com.et/v2-<RECEIPT_TOKEN>  for feedback: https://forms.gle/<ID>`
   — [justKiduss](https://github.com/justKiduss/expense-tracker/blob/main/lib/sms-parser/parser.test.ts). Expensians notes that in "received" messages the sender's account comes first and the user's own account second — [Expensians SmsReceiver.kt](https://github.com/kevofar/Expensians/blob/main/app/src/main/java/com/example/expensians/SmsReceiver.kt).
4. Credit (deposit). EN. test fixture (likely synthetic; the reference token "cbe-tx-999888" is invented):
   `Dear Customer, Your account 1**4449 was credited with ETB 5,000.00. Your current balance is ETB54,700.84. Thanks for Banking with CBE. https://mbreciept.cbe.com.et/cbe-tx-999888` — [Quatari](https://github.com/samuelmitiku393/Quatari/blob/main/app/src/test/java/com/quatari/app/domain/parser/CbeParserTest.kt)

**Family A: classic "has been debited/credited" messages, "Thank you for Banking with CBE!"**

5. Debit, transfer to a person ("transfered", with date and time; app/USSD transfer). EN. test fixture (realistic):
   `Dear <NAME>, You have transfered ETB 1,200.00 to Person X on 29/09/2026 at 16:50:06 from your account 1**********1234. Your account has been debited with a S.charge of ETB 0.50 and VAT(15%) of ETB0.08 and Disaster Fund (5%) of ETB0.03, with a total of ETB 1,200.61. Your Current Balance is ETB 800.00. Thank you for Banking with CBE! https://mbreciept.cbe.com.et/v2-<RECEIPT_TOKEN> For feedback click the link https://forms.gle/<ID>`
   — [justKiduss](https://github.com/justKiduss/expense-tracker/blob/main/lib/sms-parser/parser.test.ts). totals has a matching production regex, "CBE Transferred with S.charge and Disaster Fund (apps.cbe id= URL)": `You\s+have\s+transferred\s+ETB…\s+to\s+(?<receiver>.+?)\s+on\s+(?<date>\d{1,2}/\d{1,2}/\d{4})\s+at\s+(?<time>\d{1,2}:\d{2}:\d{2})\s+from\s+your\s+account…S\.charge…of\s+ETB…and\s+VAT\(15%\)\s+of…and\s+Disaster\s+Fund\s*\(5%\)\s+of…with\s+(?:a\s+)?total\s+of\s+ETB…Current\s+Balance\s+is\s+ETB…id=(?<reference>FT\w+)`. That version carries the receipt as `…?id=FT…` — [totals](https://github.com/detached-space/totals/blob/playstore-version/app/assets/sms_patterns.json). Older variant without fees, reconstructed from a regex: `transfered\s+ETB\s?(?<amount>…)\s+to.*?from\s+your\s+account\s+(?<account>[\d\*]+).*?Balance\s+is\s+ETB…(id=|BranchReceipt/)(?<reference>FT\w+)` ("CBE Transfer Debit") — [totals](https://github.com/detached-space/totals/blob/playstore-version/app/assets/sms_patterns.json). A truncated (multi-part) version, `Dear <NAME>, You have transfered ETB 150.00 to <NAME>`, also occurs — [justKiduss](https://github.com/justKiduss/expense-tracker/blob/main/lib/sms-parser/parser.test.ts).
6. Debit, "debited for <PAYEE NAME>" (transfer to a named person, charges included). EN. test fixture (realistic):
   `Dear Mr <NAME> your Account 1********1234 has been debited for <NAME> with ETB 1500.0 including Service charge ETB0.50 and VAT(15%) ETB0.08. Your Current Balance is ETB 20000.00. Thank you for Banking with CBE!. For feedback https://shorturl.at/<ID> for Reciept https://apps.cbe.com.et:100/BranchReceipt/FT<TXN_ID>&<8 digits>`
   — [justKiduss](https://github.com/justKiduss/expense-tracker/blob/main/lib/sms-parser/parser.test.ts). Expensians uses a regex for this form: `debited\s+for\s+(.+?)\s+with\s+ETB` — [Expensians](https://github.com/kevofar/Expensians/blob/main/app/src/main/java/com/example/expensians/SmsReceiver.kt).
7. Debit, charges itemised (older wording, with the 5% disaster fund). EN. test fixture (realistic):
   `Dear <NAME> your Account 1*********1234 has been debited with ETB100.00 .Service charge of  ETB0.4 , VAT(15%) of ETB0.06 and (5%) disaster Fund of ETB0.02 with a total of ETB100.48. Your Current Balance is ETB 20.00. Thank you for Banking with CBE! https://apps.cbe.com.et:100/BranchReceipt/FT<TXN_ID>&<8 digits>`
   Variants in the same file:
   - `.Service charge of  ETB0 , VAT(15%) of ETB0.00 and (5%) disaster Fund of ETB0.00 with a total of ETB100.`
   - `…and (5%)Disaster fund of ETB0.02. Your Current Balance…` (no total clause)
   - `.Service charge of   and VAT(15%) of . Your Current Balance…` (blank charge amounts)
   — [justKiduss](https://github.com/justKiduss/expense-tracker/blob/main/lib/sms-parser/parser.test.ts)
8. Debit, charges not itemised. EN. test fixture (realistic):
   `Dear <NAME> your Account 1*********1234 has been debited with ETB100.00 .Including Service charge and VAT(15%) with a total of ETB100.48. Your Current Balance is ETB 20.00. Thank you for Banking with CBE! https://shorturl.at/<ID>` — [justKiduss](https://github.com/justKiduss/expense-tracker/blob/main/lib/sms-parser/parser.test.ts)
9. Debit, "including Service charge … VAT" with run-together amounts. EN. test fixture (realistic):
   `Dear Mr <NAME> your Account 1****0002 has been debited with ETB 100.42 including Service charge ETB0.35ETB0.02 and VAT(15%) ETB0.05. Your Current Balance is ETB 121.04. Thank you for Banking with CBE!. For feedback https://shorturl.at/<ID>` — [justKiduss](https://github.com/justKiduss/expense-tracker/blob/main/lib/sms-parser/parser.test.ts)
10. Debit with service charge, older "Service charge of … VAT(15%) of … with a total of" form (no disaster fund). Reconstructed from regex, totals "CBE Debit with Account and Service Charge": `(?:Account|Acct)\s+(?<account>[\d\*]+).*?debited\s+with\s+ETB\s?(?<amount>…).*?(?:\.?Service charge|\.?S\.charge|…)\s+of\s+ETB\s*…\s+and\s+VAT\(15%\)\s+of\s+ETB\s*…\s+with\s+(?:a\s+)?total\s+of\s+ETB…Balance\s+is\s+ETB…(id=|BranchReceipt/)(?<reference>FT\w+)`. Also "debited with a S.charge of ETB … and 15% VAT of ETB …, with a total of ETB …" — [totals](https://github.com/detached-space/totals/blob/playstore-version/app/assets/sms_patterns.json)
11. Debit with service charge + VAT, a real SMS quoted by a user (paraphrased in a LinkedIn post, about 2025): `Dear <NAME>, your account has been debited with ETB 5,000.00. Including Service Charge + VAT (15%) your total is ETB 5,080.50. Thank you for Banking with CBE.` This may be the poster's paraphrase, not verbatim — [LinkedIn post via search](https://www.linkedin.com/in/sinodos-amaha-63005471/)
12. Debit, simple (amount and balance only). EN. test fixture (realistic):
    - `Dear <NAME> your Account 1*********1234 has been debited with ETB 100.00. Your Current Balance is ETB 20.00 Thank you for Banking with CBE! https://shorturl.at/<ID>`
    - `Dear Mr <NAME> your Account 1********1234 has been debited with ETB 450. Your Current Balance is ETB 1000.00. Thank you for Banking with CBE!. For feedback https://shorturl.at/<ID>`
    - Also with no full stop after the amount: `…has been debited with ETB 1,200.00 Your Current Balance is ETB 800.00. Thank you…`
    — [justKiduss](https://github.com/justKiduss/expense-tracker/blob/main/lib/sms-parser/parser.test.ts)
13. Debit, ATM withdrawal. EN. test fixture (realistic):
    `Dear <NAME> your Account 1********1234 has been debited for  ATM NO. 7 with ETB 1,000.00. Your Current Balance is ETB 2,500.00. Thank you for Banking with CBE! https://shorturl.at/<ID> Please give us your feedback by clicking the link below (ስላገኙት አገልግሎት የሚከተለውን ማስፈንጠሪያ በመጫን አስተያየቶን ይስጡን።)https://shorturl.at/<ID>`
    Note the double space in "for  ATM". totals has a "CBE ATM withdrawal" regex with no reference: `Account\s+(?<account>\d\*+\d+).*?debited\s+with\s+ETB\s+(?<amount>…).*?Balance\s+is\s+ETB\s+(?<balance>…)` — [justKiduss](https://github.com/justKiduss/expense-tracker/blob/main/lib/sms-parser/parser.test.ts); [totals](https://github.com/detached-space/totals/blob/playstore-version/app/assets/sms_patterns.json)
14. Debit, monthly mobile banking service fee. EN. test fixture (realistic):
    `Dear Customer your Account 1********1234 has been debited with ETB 5.75. Info: Mobile Banking Monthly Service Fee including VAT(15%) ETB0.75. Your Current Balance is ETB 120. Thank you for Banking with CBE!. Please give us your feedback by clicking the link below (ስላገኙት አገልግሎት የሚከተለውን ማስፈንጠሪያ በመጫን አስተያየቶን ይስጡን።)https://shorturl.at/<ID>`
    A no-VAT variant: `…has been debited with ETB 5. Info: Mobile Banking Monthly Service Fee. Your Current Balance is ETB 1234.00. …` — [justKiduss](https://github.com/justKiduss/expense-tracker/blob/main/lib/sms-parser/parser.test.ts)
15. Debit, CBE account to own telebirr wallet. Reconstructed from regex only; the wording is the generic debit. totals "CBE to own telebirr": `(?:Account|Acct)\s+(?<account>[\d\*]+).*?has\s+been\s+debited\s+with\s+ETB\s?(?<amount>…).*?Current\s+Balance\s+is\s+ETB\s?(?<balance>…).*?(id=|BranchReceipt/)(?<reference>FT\w+)` — [totals](https://github.com/detached-space/totals/blob/playstore-version/app/assets/sms_patterns.json)
16. Credit, generic (no sender name; old format with no link). EN. Quoted in a code comment as a real "old message" (before April 2023):
    `Dear Customer your Account 1********<ACCT4> has been credited with ETB 48801.89. Your Current Balance is ETB 79601.84. Thank you for Banking with CBE!`
    — [Muday cbe_sms_parser.dart](https://github.com/chapimenge3/Muday/blob/main/lib/src/services/sms/cbe_sms_parser.dart). The same form appears in justKiduss fixtures (`…has been credited with ETB 500. Your Current Balance is ETB 1500.00. Thank you for Banking with CBE!`) and on web pages that reproduce real texts with a "Credat" typo, `Dear Customer your Account 1********<ACCT4> has been credat with ETB 1270. Your Current Balance isETB …` (low-quality source) — [urdupoint](https://www.urdupoint.com/dictionary/english-word-Dear+Customer+your+Account+1********9602+has+been+credat+with+ETB+1270.+Your+Current+Balance+isETB+8387000.2.+Thank+you+for+Banking+with+CBE!.html)
17. Credit, capitalised "Credited". EN. test fixture (realistic): `Dear <NAME> your Account 1*********1234 has been Credited with ETB 500.00. Your Current Balance is ETB 1,500.00 Thank you for Banking with CBE! https://shorturl.at/<ID>` — [justKiduss](https://github.com/justKiduss/expense-tracker/blob/main/lib/sms-parser/parser.test.ts)
18. Credit, with sender name ("credited by"). EN. test fixture (realistic):
    `Dear Mr <NAME> your Account 1****0002 has been credited by <SENDER NAME> with ETB 1500.00. Your Current Balance is ETB 1520.43. Thank you for Banking with CBE! for Reciept https://apps.cbe.com.et:100/BranchReceipt/FT<TXN_ID>&<8 digits>` — [justKiduss](https://github.com/justKiduss/expense-tracker/blob/main/lib/sms-parser/parser.test.ts)
19. Credit, with sender name ("credited with … from <NAME>, on <date>"). Reconstructed from regex + developer comment. Expensians: `credited\s+with\s+ETB\s*-?[\d,]+(?:\.\d+)?\s+from\s+(.+?),?\s+on\s+\d` — [Expensians](https://github.com/kevofar/Expensians/blob/main/app/src/main/java/com/example/expensians/SmsReceiver.kt). IncomeTracker's comment calls this "best-effort" and says "CBE's exact wording drifts": `"Dear customer your Account 1000xxxxxxx has been Credited with ETB 500.00 from <NAME>. Your Current Balance is ETB 2,345.00. Thank you for Banking with CBE!"` — [IncomeTracker SmsParsers.kt](https://github.com/musabj1917-oss/IncomeTracker/blob/main/app/src/main/java/com/hayat/incometracker/SmsParsers.kt)
20. Credit, salary / payroll. Reconstructed from regex. totals "CBE Payroll Credit": `Account\s+(?<account>\d\*+\d+)\s+has been credited.*?ETB\s+(?<amount>…).*?Balance is ETB\s+(?<balance>…).*?/(?:BranchReceipt|Receipt)/(?<reference>[A-Z0-9]+)`. So payroll credits use the generic "has been credited" wording plus a `/BranchReceipt/` or `/Receipt/` link — [totals](https://github.com/detached-space/totals/blob/playstore-version/app/assets/sms_patterns.json)
21. Fallback / foreign currency. totals has a fallback regex that accepts `credited|debited with (ETB|USD)` and a balance phrase `Acct Bal` or `Current Balance is`. This suggests USD accounts and an "Acct Bal:" variant exist (reconstructed from regex) — [totals](https://github.com/detached-space/totals/blob/playstore-version/app/assets/sms_patterns.json)
22. Incoming from CBE into an M-PESA wallet (seen on the M-PESA side, Amharic), for reference. totals regex: `(?<amount>…)\s+ብር\s+ከ\s+Commercial\s+Bank\s+Of\s+Ethiopia-B2C.*?በ\s+(?<date>\d{1,2}/\d{1,2}/\d{2})\s+በ\s+(?<time>\d{1,2}:\d{2}\s+[AP]M)\s+ላይ\s+ተቀብለዋል።\s+የገንዘብ\s+ዝውውር\s+መለያ\s+ቁጥር\s+(?<reference>[A-Z0-9]+)\s+ነው።.*?የM-PESA\s+ቀሪ\s+ሒሳብ\s+(?<balance>…)\s+ብር` — [totals](https://github.com/detached-space/totals/blob/playstore-version/app/assets/sms_patterns.json)

**Receipt links, references, date formats**
- Three receipt link forms appear:
  - `https://apps.cbe.com.et:100/BranchReceipt/FT<10 chars>&<8 digits>` (the 8 digits are the last digits of the account) — [justKiduss](https://github.com/justKiduss/expense-tracker/blob/main/lib/sms-parser/parser.test.ts)
  - `…?id=FT…`, captured by `id=(FT\w+)` — [Muday](https://github.com/chapimenge3/Muday/blob/main/lib/src/services/sms/cbe_sms_parser.dart); [totals](https://github.com/detached-space/totals/blob/playstore-version/app/assets/sms_patterns.json)
  - newer `https://mbreciept.cbe.com.et/v2-<token>` (note "reciept"), confirmed by [dev.to/cheki](https://dev.to/cheki/how-to-tell-if-a-cbe-or-telebirr-payment-screenshot-is-fake-1nii)
- FT references look like `FT` + 2-digit year + 3-digit day-of-year + 5 chars, e.g. `FT26281TC12K`, as shown in a telebirr→CBE fixture — [justKiduss](https://github.com/justKiduss/expense-tracker/blob/main/lib/sms-parser/parser.test.ts). Receipt PDFs are named e.g. "Cbe-ReceiptFT25342RTGXW" — [Scribd](https://www.scribd.com/document/984743580/Cbe-ReceiptFT25342RTGXW)
- Dates: most CBE account SMS carry no date. The "transfered" form uses `on DD/MM/YYYY at HH:MM:SS` (24h) — [justKiduss](https://github.com/justKiduss/expense-tracker/blob/main/lib/sms-parser/parser.test.ts)
- Feedback tails: `For feedback https://shorturl.at/…`, `for feedback: https://forms.gle/…`, `For feedback click the link https://forms.gle/…`, and the Amharic tail `Please give us your feedback by clicking the link below (ስላገኙት አገልግሎት የሚከተለውን ማስፈንጠሪያ በመጫን አስተያየቶን ይስጡን።)https://shorturl.at/…` — [justKiduss](https://github.com/justKiduss/expense-tracker/blob/main/lib/sms-parser/parser.test.ts)

### Inferences
- Account masks vary: `1*********1234`, `1********1234`, `1****1234`, `1**1234`. Use `1\*+\d{4}` (Expensians' rule: "1 + stars + 4 digits").
- The ETB/amount separator is unreliable: "ETB400.00", "ETB 400.00" and "isETB" all occur. Use `ETB\s*`.
- Amounts may have 0, 1 or 2 decimals and optional commas. In fee messages, "debited with ETB X" is usually the net amount and "total of ETB Y" the gross. One fixture shows X equal to the gross, so the fee should come from (total − amount) only when total > amount.
- Classify the transaction (P2P, ATM, fee, payroll) by keywords: "for  ATM", "Info: Mobile Banking Monthly Service Fee", "debited for <NAME>", "credited by <NAME>", "You have received … from account". The base templates are shared across channels.
- "Thanks for Banking with CBE." (period, mbreciept link) marks the newer mobile-banking format. "Thank you for Banking with CBE!" marks the older branch/core-banking format. Both are live in 2026 fixtures.
- Ledgerly's current `assets/templates/baseline_templates.json` has `cbe_am_debit` / `cbe_am_credit` samples ("ውድ ደንበኛ፣ ከሂሳብ ቁጥርዎ … ተቀንሷል") and English samples with "Ref No FT…" / "for Transfer to …". No source found matches either. They appear invented and should be replaced with the formats above.

### Gaps
- No verbatim sample found for: transfer to another bank (beyond the generic "A debit transaction of … has occurred"), CBE → telebirr/M-PESA specifically, POS purchase, standing order, interest credit, cash deposit at branch, or CBE "Acct Bal" USD messages. These likely use the generic debit/credit wording, but that is unconfirmed.
- I could not reach grep.app (HTTP 429). Sourcegraph returned few hits. The CBE official site has no SMS samples.
- The CBE sender ID is "CBE" in every parser. No other bank sender ID was found.

## CBE Amharic SMS wording (bank account)

### Takeaway
I found no evidence that CBE sends Amharic debit/credit SMS for bank accounts. Every parser treats CBE bank SMS as English. The only Amharic text found is the feedback sentence appended to English messages.

### Cited Findings
- The Amharic tail on English CBE messages: `(ስላገኙት አገልግሎት የሚከተለውን ማስፈንጠሪያ በመጫን አስተያየቶን ይስጡን።)` — [justKiduss](https://github.com/justKiduss/expense-tracker/blob/main/lib/sms-parser/parser.test.ts)
- totals' production pattern file has Amharic patterns only for CBE Birr (and M-PESA), none for sender `CBE` — [totals](https://github.com/detached-space/totals/blob/playstore-version/app/assets/sms_patterns.json)
- A CBE Telegram post says SMS confirmations are sent after ATM, POS and CBE Birr transactions, but does not show wording — [CBE Telegram (via search)](https://t.me/s/combankethofficial?q=#mobilebanking&before=14552)

### Inferences
- An Amharic CBE bank template is probably unnecessary, and the existing invented Amharic templates may never match anything.

### Gaps
- Not confirmed whether CBE offers an Amharic SMS-language preference for accounts. No source shows one.

## CBE Birr wallet: wording per transaction type

### Takeaway
CBE Birr SMS (sender `CBEBirr`; totals also lists the code `CBE Birr`) use "Br." after the amount (e.g. `200.00Br.`), "Txn ID" or "transaction ID", and "CBE Birr (account) balance is …Br". The language follows the user's setting: English, Amharic or Afaan Oromo. Amharic messages use "በደረሰኝ ቁጠር <ref>" (sic) and "ሂሳብ …Br". The best evidence is production regexes. Verbatim English/Amharic samples were not found. Two Afaan Oromo samples and one voucher message appear to be real.

### Cited Findings
- Sender IDs: totals' banks.json lists `"codes": ["CBE Birr", "CBEBirr"]` and patterns use `senderId: "CBEBirr"`. The localized display name is "CBE ብር" — [totals banks.json](https://github.com/detached-space/totals/blob/playstore-version/app/assets/banks.json); [totals sms_patterns.json](https://github.com/detached-space/totals/blob/playstore-version/app/assets/sms_patterns.json)
- The USSD code is *847# (CBE Birr) — [bina.et](https://bina.et/cbe-birr-guide). Receipt service: `cbepay1.cbe.com.et` — [links.et](https://links.et/verify/cbe-birr). TIDs are 10–11 chars, e.g. "CGU9REIHHB" — [check.et docs](https://docs.check.et/guides/cbebirr); [dev.to/cheki](https://dev.to/cheki/verify-cbe-and-telebirr-payments-in-your-app-with-a-free-api-phm)
- All of the following are reconstructed from totals production regexes ([sms_patterns.json](https://github.com/detached-space/totals/blob/playstore-version/app/assets/sms_patterns.json)):
  - **Generic English send/pay/withdraw/receive**: `(?:made|paid|sent|withdrawn|received)[\s\S]*?(?<amount>…)Br\.[\s\S]*?(?:Txn\s+ID|transaction\s+ID|transaction\s+number\s+is)\s*(?<reference>…)[\s\S]*?(?:CBE\s+Birr\s+(?:account\s+)?balance\s+is|balance\s+is)\s*(?<balance>…)Br`
  - **Receive money (EN)**: `received\s+(?<amount>…)Br\.[\s\S]*?Txn\s+ID\s+(?<reference>…)[\s\S]*?CBE\s+Birr\s+account\s+balance\s+is\s+(?<balance>…)Br`
  - **Airtime received (EN)**: `received\s+(?<amount>…)Br\.\s+airtime[\s\S]*?Thank\s+you\s+for\s+choosing\s+CBE\s+Birr`. This shows the sign-off "Thank you for choosing CBE Birr".
  - **Bill payment (EN, no balance)**: `paid\s+(?<amount>…)Br\.\s+bill\s+payment[\s\S]*?Txn\s+ID\s+(?<reference>…)`
  - **Ticket purchase (EN)**: `(?<amount>…)Br\.Br\s+Ticket\s+purchase[\s\S]*?with\s+(?<reference>…)\s+transaction\s+ID` (note the doubled "Br.Br")
  - **Saving deposit/withdrawal (EN)**: `you\s+made\s+a\s+(?<operation>withdrawal|[\d,.]+Br\.\s+birr\s+Deposit)[\s\S]*?Txn\s+ID\s+is?\s*(?<reference>…)[\s\S]*?CBE\s+Birr\s+account\s+balance\s+is\s+(?<balance>…)Br`
  - **Reversal (EN, credit)**: `reversal\s+of\s+transaction\s+(?<reference>…)[\s\S]*?(?<amount>…)Br\.\s+is\s+credited[\s\S]*?CBE\s+Birr\s+balance\s+is\s+(?<balance>…)Br`
  - **ATM cash-out voucher (EN)**: `voucher\s+number\s+is\s+(?<reference>…),\s+Amount\s+(?<amount>…)Br`
  - **Amharic credit**: `(?<amount>…)Br\.[\s\S]*?በቀን[\s\S]*?በደረሰኝ\s+ቁጠር\s+(?<reference>…)[\s\S]*?ሂሳብ\s+(?<balance>…)Br`
  - **Amharic transaction (generic, ref first or amount first)**: `(?:ደረሰኝ|ቁጥር)\s+(?<reference>…)[\s\S]*?(?<amount>…)Br\.[\s\S]*?(?:ቀሪ\s+ሂሳብ|ሂሳብ)\s+(?<balance>…)Br`
  - **Afaan Oromo**: `lakkoofsa\s+nagahee\s+(?<reference>…)[\s\S]*?qarshii(?:n)?\s+(?<amount>…)Br\.[\s\S]*?Hafteen\s+herreega[\s\S]*?(?<balance>…)Br`
- Afaan Oromo, ATM withdrawal (cash out). Test fixture (looks real: real-format TID and date):
  `Kabajamoo maamilaa, gaafa 06/11/26 14:57, lakkoofsa nagahee <TXN_ID>tiin qarshii 200.00Br., 000005 - ATM irraa baastaniirtu. Hafteen herreega CBE Birr keessanii 348.80Br. dha. Galatoomaa!` — [verifyetb-open test](https://github.com/TheWadeh/verifyetb-open/blob/main/app/src/test/java/com/verifyetb/app/parser/SmsParserPipelineTest.kt)
- Afaan Oromo, money received/deposited. Test fixture (looks real):
  `Kabajamoo maamilaa, gaafa 12/11/26 08:51, lakkoofsa nagahee <TXN_ID> tiin qarshiin 5,000.00Br. herreega CBE Birr tti galeera. Hafteen herreega keessanii 5,348.80Br. dha. Galatoomaa!` — [verifyetb-open](https://github.com/TheWadeh/verifyetb-open/blob/main/app/src/test/java/com/verifyetb/app/parser/SmsParserPipelineTest.kt)
- ATM voucher expiry reminder (not a transaction). Test fixture (looks real):
  `200.00Br.. The voucher will expire after 24 Hr at 07/11/26 14:53. Cash out the money from your nearby CBE ATM. Thank you!` — [verifyetb-open](https://github.com/TheWadeh/verifyetb-open/blob/main/app/src/test/java/com/verifyetb/app/parser/SmsParserPipelineTest.kt)
- Date format inside CBE Birr messages is `DD/MM/YY HH:MM` (2-digit year, 24h), per the Oromo samples above. The Amharic form contains "በቀን" (on date).
- Likely synthetic fixtures (do not use as templates): `Dear Customer, You have transfered ETB 1,200.00 to <NAME> (<PHONE>). Service fee is ETB 1.50. Your current balance is ETB 3,400.00. https://cbepay1.cbe.com.et/aureceipt?TID=<TXN_ID>&PH=<PHONE>` and `You have received <PHONE> ETB 300.00 in your CBE Birr account. Your new balance is ETB 900.00.` These use "ETB" before the amount, which contradicts the "…Br." format in every production regex. The receipt URL shape `cbepay1.cbe.com.et/aureceipt?TID=…&PH=…` is plausible, since links.et confirms the cbepay1 host — [verifyetb-open](https://github.com/TheWadeh/verifyetb-open/blob/main/app/src/test/java/com/verifyetb/app/parser/SmsParserPipelineTest.kt); [links.et](https://links.et/verify/cbe-birr)
- How CBE Birr appears on other providers' SMS: Ledgerly's existing M-PESA sample shows "received … Birr from   CBE Birr               - <NAME>" (local repo `assets/templates/baseline_templates.json`, origin unverified).

### Inferences
- CBE Birr amount regex: `([\d,]+(?:\.\d+)?)\s*Br\.` (no space before "Br."). Balance: `balance is\s*([\d,]+(?:\.\d+)?)Br` (EN) or `ሂሳብ\s+([\d,]+(?:\.\d+)?)Br` (AM). Reference: after "Txn ID", "transaction ID", "ደረሰኝ ቁጠር/ቁጥር" or "lakkoofsa nagahee".
- Direction: credit cues are "received", "is credited", "Deposit", "galeera", and the Amharic credit with "በቀን". Debit cues are "sent", "paid", "withdrawn", "withdrawal", "baastaniirtu".
- Ledgerly's current `cbe_en_debit` / `cbe_en_credit` templates list `CBEBirr` as a sender. That is wrong: CBE Birr never uses the "has been debited with ETB" wording.

### Gaps
- No full verbatim English or Amharic CBE Birr SMS found for: send money (P2P), receive money, merchant payment, cash in at agent, cash out at agent, airtime purchase, bill payment, or wallet → CBE account transfer. Only the regex skeletons above are available. Collecting real samples from users is recommended.
- No source documents a change in CBE Birr wording over time. The "CBE Birr Plus"/app rebrand may have changed formats (unverified).

## Format changes over time

### Takeaway
There are three generations: (1) before 2023, no link: "Dear Customer your Account … has been credited with ETB …. Your Current Balance is ETB …. Thank you for Banking with CBE!"; (2) about 2023–2025, the same text plus an `apps.cbe.com.et:100/BranchReceipt/FT…&…` or `?id=FT…` receipt link and shorturl feedback links, with service charge + VAT(15%) clauses; (3) 2025–2026, a 5% "Disaster Fund"/"Disaster Recovery" levy is added, and mobile-banking messages move to "You have successfully transferred / A debit transaction of … has occurred / You have received … Thanks for Banking with CBE. https://mbreciept.cbe.com.et/v2-…".

### Cited Findings
- Muday's code (Jan 2025) treats messages without a link as "old" and says they must be dated before April 2023. Linked messages carry `id=FT…` — [Muday](https://github.com/chapimenge3/Muday/blob/main/lib/src/services/sms/cbe_sms_parser.dart)
- 2026 fixtures contain both the "Disaster Fund (5%)"/"(5%) disaster Fund" wording and the "Disaster Recovery(5%)" wording — [justKiduss](https://github.com/justKiduss/expense-tracker/blob/main/lib/sms-parser/parser.test.ts); [Quatari](https://github.com/samuelmitiku393/Quatari/blob/main/app/src/test/java/com/quatari/app/domain/parser/CbeParserTest.kt). The telebirr side mentions an "Ethiopian Disaster Risk Management fund (5% of your loan amount)" levy in late 2026 — [justKiduss](https://github.com/justKiduss/expense-tracker/blob/main/lib/sms-parser/parser.test.ts)
- totals keeps both old regexes (`BranchReceipt/`, `id=`) and new ones (`https?://[^\s/]+/<token>`) side by side, so both formats are in use — [totals](https://github.com/detached-space/totals/blob/playstore-version/app/assets/sms_patterns.json)

### Inferences
- Templates should treat the receipt link and the fee clauses as optional. They should accept both "Thank you for Banking with CBE!" and "Thanks for Banking with CBE.", and both "Current Balance is" and "current balance is" (case-insensitive).

### Gaps
- Exact start dates of the mbreciept/v2 format and of the 5% disaster levy on CBE SMS were not found in any dated source.
