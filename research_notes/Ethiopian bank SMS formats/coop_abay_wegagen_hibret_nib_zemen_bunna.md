# SMS notification formats: Coopbank (incl. Coopay-Ebirr), Abay, Wegagen, Hibret, Nib, Zemen, Bunna

Research date: 2026-12-17. Method: web search (very sparse for these banks), plus shallow clones of public GitHub projects that parse Ethiopian bank SMS: relayon, tsi_birr, Track-wallet, kise, cheki-mobile, ethio-bank-sms-parser, expense-tracker. grep.app returned HTTP 429 and was not usable. No blog, Reddit, Telegram or official FAQ page with verbatim SMS text for these banks turned up.

Confidence labels:
- **verbatim real SMS (masked)**: a real message with personal data masked by the repo author. I replaced the remaining personal data with placeholders.
- **test fixture**: a string in a test, origin not stated.
- **reconstructed from regex**: wording inferred from a parser regex. The literal tokens in the regex are reliable. Text between tokens (`.*?`) is unknown.
- **fictional**: the repo says the message is made up. Do not use it as a template.

---

## Q1. Hibret Bank (formerly United Bank)

### Takeaway
This is the best-covered bank in this group. Real masked English SMS for incoming mobile transfers, outgoing transfers to telebirr, outgoing IPS transfers, and balance enquiries come from the relayon project, whose README says every reader "is tested against real (masked) messages". The wording is "Dear customer, Please be informed that ETB <amt> <description> is made to/from your account …". No Amharic sample was found.

### Cited Findings
- **CREDIT, incoming mobile funds transfer (English, verbatim real SMS, masked).** Double spaces are as in the source:
  `Dear customer, Please be informed that ETB 300 Mobile Funds Transfer is made to your account 474041*******013 from <NAME> ,Remarks - <REMARK> . Available Balance : 6746.14 Current Balance : 6746.14  .For further queries please call 995. United, We Prosper!`
  — [relayon SmsParserTest.kt](https://github.com/tsegayegiz/relayon/blob/HEAD/android/app/src/test/java/com/relayon/app/core/SmsParserTest.kt) (repo last commit 2026-12-14)
- **DEBIT, outgoing transfer to telebirr via mobile (verbatim real SMS, masked):**
  `Dear customer, Please be informed that ETB 10012 Outgoing Transfer To Tele-Birr Via Mobile is made from your account 474041*******013  . Available Balance : 6452.14`
  — [relayon SmsParserTest.kt](https://github.com/tsegayegiz/relayon/blob/HEAD/android/app/src/test/java/com/relayon/app/core/SmsParserTest.kt)
- **DEBIT, outgoing instant payment to another bank (IPS) (verbatim real SMS, masked).** The amount carries a minus sign:
  `Dear customer, Please be informed that ETB -10027.6 Outgoing Instant Payment To Other Bank - (Ips) is made from your account 474041*******013  . Available Balance : 15458.92`
  — [relayon SmsParserTest.kt](https://github.com/tsegayegiz/relayon/blob/HEAD/android/app/src/test/java/com/relayon/app/core/SmsParserTest.kt)
- **NON-TRANSACTION, balance enquiry from the "Hibir Mobile" app (verbatim, masked).** relayon marks this as ignored:
  `Dear Customer,  Account No : 4740************13 Account Name : <NAME>  is  Available Balance ETB 419.37 Current Balance   ETB 419.37  Hibir Mobile`
  — [relayon SmsParserTest.kt](https://github.com/tsegayegiz/relayon/blob/HEAD/android/app/src/test/java/com/relayon/app/core/SmsParserTest.kt)
- relayon detects direction with these keywords: debit `is made from your account`, `outgoing`, `cash withdrawal`, `ATM`; credit `is made to your account`, `salary credit`, `transfer from`, `transfer made by`. — [relayon SmsParser.kt](https://github.com/tsegayegiz/relayon/blob/HEAD/android/app/src/main/java/com/relayon/app/core/SmsParser.kt)
- **Sender IDs:** relayon matches `HIBRETBANK` and `HIBRET`, and its test asserts sender `"HibretBank"`. — [relayon BankCatalog.kt](https://github.com/tsegayegiz/relayon/blob/HEAD/android/app/src/main/java/com/relayon/app/core/BankCatalog.kt). kise also lists `hibret`, `hibretbank`, `unitedbank` and short code `8818`. — [kise providers.dart](https://github.com/SoloAk21/kise/blob/HEAD/lib/core/sms/providers.dart). ethio-bank-sms-parser uses `Hibret` and `UnitedBank`. — [registry.ts](https://github.com/eyobbegashaw/ethio-bank-sms-parser/blob/HEAD/packages/core/src/registry.ts)
- **Related, an M-PESA SMS showing Hibret as payer (Amharic, sender M-PESA, not Hibret).** Money sent from a Hibret account into M-PESA appears as `9000811 - Hibret Bank S.C-B2C`:
  `ውድ <NAME>፣ 2,000.00 ብር ከ 9000811 - Hibret Bank S.C-B2C በ 13/3/26 በ 4:43 PM ላይ ተቀብለዋል። የገንዘብ ዝውውር መለያ ቁጥር <TXN_ID> ነው። የእርስዎ አሁን ያለው የM-PESA ቀሪ ሒሳብ 2,369.00 ብር ነው።`
  — [relayon SmsParserTest.kt](https://github.com/tsegayegiz/relayon/blob/HEAD/android/app/src/test/java/com/relayon/app/core/SmsParserTest.kt)

### Inferences
- Template skeleton: `Dear customer, Please be informed that ETB (-?[\d,.]+) (.+?) is made (to|from) your account ([\d*]+)(?: from (.+?) ,Remarks - (.*?) \.)?\s*\.?\s*Available Balance : ([\d,.]+)`. "to" means credit and "from" means debit. The description text (for example "Mobile Funds Transfer", "Outgoing Transfer To Tele-Birr Via Mobile", "Outgoing Instant Payment To Other Bank - (Ips)") is a useful merchant or channel label.
- Amounts can have no decimals (`300`, `10012`) and can carry a leading minus sign. These samples have no date and no transaction reference, so the parser has to use the SMS receive time.
- The tagline "United, We Prosper!" is still used after the rebrand from United Bank.

### Gaps
- No ATM, POS, salary or Amharic Hibret samples, and no reference or receipt URL format.
- No sample from the HibrePay wallet.

---

## Q2. Zemen Bank

### Takeaway
No verbatim SMS text was found, but tsi_birr has eight detailed Zemen regexes, which makes the wording fairly reliable. Zemen uses dates like `DD-Mon-YYYY`, the forms "A/c No." and "Available Bal. is Birr", and a receipt link `https://share.zemenbank.com/rt/<REF>/pdf`. Transfer receipts appear to use `.../ft/<REF>`. Sender ID is `Zemen`.

### Cited Findings
All of the following are **reconstructed from regex** in [tsi_birr assets/sms_patterns.json](https://github.com/daveragos/tsi_birr/blob/HEAD/assets/sms_patterns.json) (repo last commit 2026-08-10), with sender `Zemen`:
- **ATM withdrawal (DEBIT):**
  regex `Birr\s+(?<amount>[\d,]+(?:\.\d+)?)\s+ATM\s+cash\s+withdrawal\s+has\s+been\s+made\s+from\s+A\/c\s+No\.\s+(?<account>[\dx]+)\s+on\s+(?<date>\d{1,2}-[A-Za-z]{3}-\d{4})\s*\.\s*[\s\S]*?The\s+A\/c\s+Available\s+Bal\.\s+is\s+Birr\s+(?<balance>[\d,]+(?:\.[\d]+)?)[\s\S]*?https?:\/\/share\.zemenbank\.com\/rt\/(?<reference>[A-Za-z0-9]+)\/pdf`
  Reconstructed: `Birr <AMT> ATM cash withdrawal has been made from A/c No. <ACCOUNT_MASKED> on <DD-Mon-YYYY>. … The A/c Available Bal. is Birr <BAL> … https://share.zemenbank.com/rt/<REF>/pdf`. The account mask uses `x`.
- **Account debit (transfer):**
  regex `account\s+(?<account>[0-9xX*]+).*?debited\s+with\s+(?:ETB|Birr)\s+(?<amount>[0-9,.]+).*?on\s+(?<date>[0-9]{1,2}-[a-zA-Z]{3}-[0-9]{4}).*?Balance\s+is\s+(?:ETB|Birr)\s*(?<balance>[0-9,.]*?)(?:\s|\.|To).*?ft\/(?<reference>[A-Z0-9]+)`
  Reconstructed: `… account <ACCOUNT_MASKED> … debited with ETB <AMT> … on <DD-Mon-YYYY> … Balance is ETB <BAL>. … …/ft/<REF>`. The receipt link path contains `ft/`, probably `share.zemenbank.com/ft/<REF>` (inferred).
- **Zemen to telebirr (DEBIT):** same shape, with `debited with ETB`, `on DD-Mon-YYYY`, `Balance is ETB`, and an optional `ft/<ref>`.
- **Account credit:**
  regex `account\s+(?<account>[\dx]+)\s+has\s+been\s+credited\s+with\s+ETB\s+(?<amount>[\d,.]+).*?with\s+reference\s+(?<reference>[A-Z0-9]+)\s+on\s+(?<date>\d{1,2}-[A-Za-z]{3}-\d{4}).*?Current\s+Balance\s+is\s+ETB\s+(?<balance>[\d,.]+)`
  Reconstructed: `… account <ACCOUNT_MASKED> has been credited with ETB <AMT> … with reference <REF> on <DD-Mon-YYYY> … Current Balance is ETB <BAL>`.
- **Credit from another bank:** `account <acct> … credited with ETB <amt> … on <DD-Mon-YYYY> … Balance is ETB <bal>`. No reference.
- **Inward RTGS (CREDIT):**
  regex `Birr\s+(?<amount>[\d,]+(?:\.\d+)?)\s+Inward\s+RTGS\s+transfer.*?to\s+A\/c\s+No\.\s+(?<account>[\dx]+)\s+on\s+(?<date>\d{1,2}-[A-Za-z]{3}-\d{4}).*?Available\s+Bal\.\s+is\s+Birr\s+(?<balance>[\d,]+\.\d{2})`
  Reconstructed: `Birr <AMT> Inward RTGS transfer … to A/c No. <ACCOUNT_MASKED> on <DD-Mon-YYYY> … Available Bal. is Birr <BAL>`.
- **Receipt link:** `https://share.zemenbank.com/rt/{ref}/pdf`. Zemen references start with `ETTB` followed by digits (cheki regex `^ETTB[0-9A-Z]{5,}$`). — [cheki-mobile parsers.dart](https://github.com/L3von36/cheki-mobile/blob/HEAD/lib/core/receipt_verify/parsers.dart); [cheki-mobile reference_shape.dart](https://github.com/L3von36/cheki-mobile/blob/HEAD/lib/core/receipt_verify/reference_shape.dart)
- **Sender IDs:** tsi_birr uses `Zemen`, with `"Zemen Bank"` in banks.json. relayon uses `ZEMENBANK` and `ZEMEN`. kise uses `zemen` and `zemenbank`. — [tsi_birr banks.json](https://github.com/daveragos/tsi_birr/blob/HEAD/assets/banks.json); [relayon BankCatalog.kt](https://github.com/tsegayegiz/relayon/blob/HEAD/android/app/src/main/java/com/relayon/app/core/BankCatalog.kt); [kise providers.dart](https://github.com/SoloAk21/kise/blob/HEAD/lib/core/sms/providers.dart)

### Inferences
- Zemen has two wording families. One is "Birr X … A/c No. … Available Bal. is Birr" (ATM, RTGS). The other is "account … debited/credited with ETB … Balance is ETB" (transfers).
- Parse dates with the pattern `d-MMM-yyyy`.

### Gaps
- No verbatim full SMS. Opening phrases ("Dear …") and the text between regex tokens are unknown. No Amharic or POS samples.

---

## Q3. Nib International Bank

### Takeaway
There is only regex-level evidence. Nib uses "Account <masked> has been Debited/Credited with ETB <amt> On DD MON YYYY Ref: <REF> … Current Balance is ETB <bal>", with capitalised Debited, Credited and On. Sender is `NIB`. Nib wallet and transfer receipts are on the eBirr platform (`receipt.ebirr.com/nib/...`).

### Cited Findings
- **DEBIT, reconstructed from regex:**
  `Account\s+(?<account>[\d\*]+)\s+has\s+been\s+Debited\s+with\s+ETB\s+-?(?<amount>[\d,.]+)\s+On\s+(?<date>\d{1,2}\s+[A-Z]{3}\s+\d{4})\s+Ref:\s+(?<reference>[A-Z0-9]+).*?Current\s+Balance\s+is\s+ETB\s+(?<balance>[\d,.]+)`
  Reconstructed: `… Account <ACCOUNT_MASKED> has been Debited with ETB <AMT> On <DD MON YYYY> Ref: <REF> … Current Balance is ETB <BAL>`. The month is upper case (for example `12 MAR 2026`) and the amount may have a minus sign. Variants "with Charges" and "Telebirr/Service Charge" put extra text between the amount and `On`. — [tsi_birr sms_patterns.json](https://github.com/daveragos/tsi_birr/blob/HEAD/assets/sms_patterns.json)
- **CREDIT, reconstructed from regex:**
  `Account\s+(?<account>[\d\*]+)\s+has\s+been\s+Credited\s+with\s+ETB\s+(?<amount>[\d,.]+)\s+On\s+(?<date>\d{1,2}\s+[A-Z]{3}\s+\d{4}).*?Ref:\s+(?<reference>[A-Z0-9]+).*?Current\s+Balance\s+is\s+ETB\s+(?<balance>[\d,.]+)` — [tsi_birr sms_patterns.json](https://github.com/daveragos/tsi_birr/blob/HEAD/assets/sms_patterns.json)
- **Sender ID:** `NIB`. — [tsi_birr banks.json](https://github.com/daveragos/tsi_birr/blob/HEAD/assets/banks.json)
- **Receipts:** "Works for receipts shared via receipt.ebirr.com — Nib, Wegagen, Ahadu, KAAFI, Coopay and others." — [cheki-mobile models.dart](https://github.com/L3von36/cheki-mobile/blob/HEAD/lib/core/receipt_verify/models.dart)

### Gaps
- No verbatim Nib SMS and no Amharic. ATM, POS and salary wording are unknown.

---

## Q4. Wegagen Bank (incl. E-birr)

### Takeaway
One real text from Wegagen's transfer receipt was found: the QR on a receipt decodes to SMS-style prose with a `transinfo.wegagenbanksc.com.et:8183/?id=` link. A test also shows the SMS can contain "Dear Customer, thank you for choosing Wegagen Bank." plus the link. No full debit or credit alert was found.

### Cited Findings
- **Outgoing transfer, receipt/QR text (verbatim real text, masked).** cheki-mobile says it was "Decoded from the QR on the user's Wegagen receipt screenshot: the link sits inside SMS prose":
  `Amount ETB-2000 is Transferred From : <NAME> 1*****<ACCOUNT_MASKED> To --- (2519*****<PHONE_MASKED>), with transaction ID: <TXN_ID> on date Sat Sep 19 2026. For more information, click here: https://transinfo.wegagenbanksc.com.et:8183/?id=<TXN_ID_LONG> - Wegagen Bank.`
  In the original, the transaction ID is 15 characters (`150TBAW…`) and the `?id=` value is the same ID with extra characters appended (24 characters). — [cheki-mobile test/extra_banks_test.dart](https://github.com/L3von36/cheki-mobile/blob/HEAD/test/extra_banks_test.dart) (repo commit 2026-11-13)
- **SMS fragment (test fixture):** `Dear Customer, thank you for choosing Wegagen Bank. https://transinfo.wegagenbanksc.com.et:8183/?id=<TXN_ID_LONG>` — [cheki-mobile test/extra_banks_test.dart](https://github.com/L3von36/cheki-mobile/blob/HEAD/test/extra_banks_test.dart)
- **Receipt URL:** `https://transinfo.wegagenbanksc.com.et:8183/?id=<ref>`. Wegagen references start with `150` (seen: `150TBAW…`). Wegagen wallet receipts are also on `receipt.ebirr.com/wegagen/…`. — [cheki-mobile parsers/models](https://github.com/L3von36/cheki-mobile/blob/HEAD/lib/core/receipt_verify/models.dart)
- **Sender IDs:** `WEGAGEN` and `WEGAGENBANK` (relayon); `Wegagen` and `WegagenBank` (ethio-bank-sms-parser). — [relayon BankCatalog.kt](https://github.com/tsegayegiz/relayon/blob/HEAD/android/app/src/main/java/com/relayon/app/core/BankCatalog.kt); [ethio-bank-sms-parser registry.ts](https://github.com/eyobbegashaw/ethio-bank-sms-parser/blob/HEAD/packages/core/src/registry.ts)
- Wegagen's FAQ says customers receive an SMS confirmation after any transaction, but does not show the text. — [Wegagen FAQ](https://www.wegagen.com/FAQ)

### Inferences
- `Amount ETB-<amt> is Transferred From : <name> <acct> To <dest> …, with transaction ID: <id> on date <EEE MMM dd yyyy>` is a plausible outgoing-transfer template. The minus sign marks a debit, and the date uses JavaScript `Date.toDateString()` style.

### Gaps
- No credit, ATM, POS, Amharic or E-birr wallet SMS for Wegagen.

---

## Q5. Cooperative Bank of Oromia (Coopbank) and Coopay-Ebirr wallet

### Takeaway
No real Coopbank account SMS was found. The only Coopbank-account "sample" online is explicitly fictional. For the Coopay-Ebirr wallet, tsi_birr has regexes for send and receive messages that share the Ebirr/Kaafi platform wording ("Id: X, You sent ETB …" and "Ref: X Confirmed. ETB … Received from …"). Sender IDs include `COOPayEBIRR`, `EBIRR-COOPay`, `COOPay` and `COOPAY`.

### Cited Findings
- **Coopay-Ebirr SEND (DEBIT), reconstructed from regex:**
  `(?:EBIRR-COOPay->|\[-EBIRR-COOPay-\])?\s*Id:\s*(?<reference>[0-9A-Z]+),\s*You\s+sent\s+ETB\s*(?<amount>[0-9,.]+)(?:,\s*Charges:\s*ETB\s*(?<serviceCharge>[0-9,.]+)\s+with\s+VAT:\s*ETB\s*(?<vat>[0-9,.]+))?\s+to\s+(?<name>.*?)\s*\((?<phone>[^)]+)\)\s+at\s+(?<date>\d{2}/\d{2}/\d{2}\s+\d{2}:\d{2}:\d{2}),\s*Your\s+Balance\s+is\s+ETB\s*(?<balance>[0-9,]+(?:\.[0-9]+)?)`
  Reconstructed: `[-EBIRR-COOPay-] Id: <TXN_ID>, You sent ETB<AMT>, Charges: ETB<FEE> with VAT: ETB<VAT> to <NAME> (<PHONE>) at <DD/MM/YY HH:mm:ss>, Your Balance is ETB<BAL>`. The prefix and the charges clause are optional. — [tsi_birr sms_patterns.json](https://github.com/daveragos/tsi_birr/blob/HEAD/assets/sms_patterns.json)
- **Coopay-Ebirr RECEIVE (CREDIT), reconstructed from regex:**
  `(?:EBIRR-COOPay->|\[-EBIRR-COOPay-\])?\s*Ref:\s*(?<reference>[0-9A-Z]+)\s+Confirmed\.\s*ETB\s*(?<amount>[0-9,.]+)\s+Received\s+from\s+(?<name>.*?)\s*\((?<phone>[^)]+)\),\s*Date:\s*(?<date>\d{2}/\d{2}/\d{2}\s+\d{2}:\d{2}:\d{2}),\s*your\s+new\s+A/C\s+balance\s+is\s+ETB\s*(?<balance>[0-9,.]+)`
  Reconstructed: `Ref: <TXN_ID> Confirmed. ETB<AMT> Received from <NAME> (<PHONE>), Date: <DD/MM/YY HH:mm:ss>, your new A/C balance is ETB<BAL>`. — [tsi_birr sms_patterns.json](https://github.com/daveragos/tsi_birr/blob/HEAD/assets/sms_patterns.json)
- The Kaafi Ebirr wallet uses identical regexes, with prefix `EBIRR-KAAFI` and senders `EBIRR`, `EBIRR-KAAFI`, `KAAFI`. This suggests a shared Ebirr platform template. — [tsi_birr sms_patterns.json](https://github.com/daveragos/tsi_birr/blob/HEAD/assets/sms_patterns.json); [tsi_birr banks.json](https://github.com/daveragos/tsi_birr/blob/HEAD/assets/banks.json)
- **Coopay sender IDs:** `COOPayEBIRR`, `EBIRR-COOPay`, `COOPay`, `COOPAY` (tsi_birr). kise also lists `coopay`, `coopayebirr`, and short codes `836` and `602`. — [tsi_birr banks.json](https://github.com/daveragos/tsi_birr/blob/HEAD/assets/banks.json); [kise providers.dart](https://github.com/SoloAk21/kise/blob/HEAD/lib/core/sms/providers.dart)
- **Coopay receipt URL:** `https://receipt.ebirr.com/coopay/<TOKEN>` ("Coopay (Cooperative Bank of Oromia) receipts ride the eBirr platform under the `coopay` tenant … The old `coop` slug never existed."). — [cheki-mobile parsers.dart](https://github.com/L3von36/cheki-mobile/blob/HEAD/lib/core/receipt_verify/parsers.dart)
- **Coopbank account sender IDs:** `COOPBANK`, `COOP`, `CBO` (relayon); `Coopbank`, `COOP`, `CBO` (expense-tracker); `COOP`, `Coopbank` (ethio-bank-sms-parser). — [relayon BankCatalog.kt](https://github.com/tsegayegiz/relayon/blob/HEAD/android/app/src/main/java/com/relayon/app/core/BankCatalog.kt); [expense-tracker rules.ts](https://github.com/yinebebt/expense-tracker/blob/HEAD/src/app/parsing/rules.ts)
- **Fictional, do not use:** expense-tracker's "Coopbank ATM withdrawal" (`Dear Member, ETB 1,000.00 has been withdrawn from your account … at ATM … Ref: … Available Balance ETB …`) is in a file headed "Fictional messages. … formats are approximations to be replaced with redacted real samples." — [expense-tracker fictional-sms.ts](https://github.com/yinebebt/expense-tracker/blob/HEAD/src/app/parsing/fixtures/fictional-sms.ts)
- Odit (a commercial Ethiopian SMS tracker) lists Coopbank and "COOPay Ebirr" separately ("COOPay from Coopbank"), so they are distinct senders. — [odit.et](https://odit.et/)

### Gaps
- No real Coopbank account (debit or credit) SMS, and no Amharic or Afaan Oromo wording for Coopbank or Coopay.

---

## Q6. Abay Bank

### Takeaway
No Abay SMS wording was found. Only the receipt URL format is known: `https://abaymobile.com.et/info/<REF>`, with references like `135FTRM…` (27 characters). Sender IDs guessed by other apps are `ABAYBANK` and `ABAY`.

### Cited Findings
- **Receipt link:** `https://abaymobile.com.et/info/<REF>`. The example reference starts with `135FT`. A test fixture shows `Open your receipt: https://abaymobile.com.et/info/…` embedded in prose. — [cheki-mobile test/extra_banks_test.dart](https://github.com/L3von36/cheki-mobile/blob/HEAD/test/extra_banks_test.dart)
- **Sender IDs** (app guesses, not confirmed): `ABAYBANK` and `ABAY` (relayon); `abay` and `abaybank` (kise). — [relayon BankCatalog.kt](https://github.com/tsegayegiz/relayon/blob/HEAD/android/app/src/main/java/com/relayon/app/core/BankCatalog.kt); [kise providers.dart](https://github.com/SoloAk21/kise/blob/HEAD/lib/core/sms/providers.dart)
- kise's roadmap lists Abay, Zemen, Wegagen, Coop, Hibret, Nib and Bunna as "needs real sample messages from users", which confirms public samples are scarce. — [kise docs/04-roadmap.md](https://github.com/SoloAk21/kise/blob/HEAD/docs/04-roadmap.md)

### Gaps
- No debit, credit, ATM, POS, salary or Amharic wording for Abay.

---

## Q7. Bunna Bank

### Takeaway
Only one regex exists, for a deposit (credit) message: "deposit of <amt> ETB … BY [FROM] <name> on …". Sender IDs are `Bunna` and `BunnaBank`.

### Cited Findings
- **CREDIT, deposit, reconstructed from regex** (case-insensitive, applied after whitespace is compacted):
  `/deposit of\s*(?<amount>[\d,.]+)\s*etb.*?\bBY\s+(?:FROM\s+)?(?<merchant>.+?)\s+on\b/i`
  Reconstructed: `… deposit of <AMT> ETB … BY [FROM] <NAME> on <DATE> …`. The amount comes before "ETB", and "BY" and "FROM" are probably upper case in the original. — [Track-wallet parser.ts](https://github.com/jossy-dude/Track-wallet/blob/HEAD/packages/core/src/parser.ts) (repo commit 2026-04-30)
- **Sender IDs:** `bunna` and `bunnabank` (Track-wallet, whose app UI uses `BunnaBank`); `BUNNABANK` and `BUNNA` (relayon); `Bunna` (ethio-bank-sms-parser). — [Track-wallet parser.ts](https://github.com/jossy-dude/Track-wallet/blob/HEAD/packages/core/src/parser.ts); [relayon BankCatalog.kt](https://github.com/tsegayegiz/relayon/blob/HEAD/android/app/src/main/java/com/relayon/app/core/BankCatalog.kt)
- Not Bunna Bank: tsi_birr's "M-PESA Promotional Credit (Bunna)" is an M-PESA "Bunna for the Day" promotion (coffee), not the bank. — [tsi_birr sms_patterns.json](https://github.com/daveragos/tsi_birr/blob/HEAD/assets/sms_patterns.json)

### Gaps
- No debit, ATM, POS, Amharic or receipt URL for Bunna.

---

## Cross-cutting notes and gaps

### Takeaway
Public verbatim SMS for these banks is scarce. Hibret has real masked samples. Zemen, Nib and Coopay-Ebirr have detailed regexes. Wegagen has a real receipt/QR text. Coopbank account, Abay and Bunna have little or nothing usable. No Amharic SMS was found for any of these banks.

### Cited Findings
- ethio-bank-sms-parser marks Coopbank, Wegagen and Hibret as "[Experimental]", and Nib, Zemen and Bunna as "[Planned]", with no templates. — [ethio-bank-sms-parser README](https://github.com/eyobbegashaw/ethio-bank-sms-parser/blob/HEAD/README.md)
- Web searches for exact phrases (Coopbank, Wegagen, Abay, Bunna, and Hibret's "is made to your account") returned no forum, Telegram or blog quotes. — [Wegagen FAQ](https://www.wegagen.com/FAQ); [odit.et](https://odit.et/)

### Inferences
- For the app, the most reliable templates to ship now are Hibret (verbatim), Zemen and Nib (detailed regexes), and Coopay-Ebirr (detailed regexes). Coopbank, Abay, Wegagen alerts and Bunna should use a generic fallback ("debited/credited with ETB <amt>" plus balance keywords) until real samples are collected from users.

### Gaps
- Amharic wording for all seven banks.
- Real Coopbank, Abay and Bunna debit and credit SMS.
- grep.app and GitHub code search could not be used (HTTP 429, and no authentication), so other repos may hold more samples.
