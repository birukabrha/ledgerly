# SMS notification wording: M-PESA Ethiopia, Awash Bank, Dashen Bank, Bank of Abyssinia

Research date: 2026-12-17. Method: web search plus reading source and test files from open-source Ethiopian SMS-tracker projects on GitHub. Direct code search (grep.app API and GitHub code search) could not be used: grep.app returned HTTP 429, `gh` is not installed, and a curl-based query was blocked by the sandbox. Coverage is therefore narrower than a full code search would give.

**Read this first about confidence.** No official bank or Safaricom page publishes SMS templates. Every sample below comes from one of these:
- (a) the formats the user already had (real SMS);
- (b) open-source test fixtures. These are of two kinds. Kise says its fixtures "follow the wording real banks use", with names, numbers and references made up. yinebebt/expense-tracker says outright that its fixtures are fictional: "formats are approximations to be replaced with redacted real samples."
- (c) regexes in parser source code, marked "reconstructed from regex".

Treat (b) and (c) as hints for building tolerant regexes, not as confirmed verbatim wording. Names, numbers and IDs in fixtures are already fictional; where I replaced them, I used placeholders.

Sources used:
- Kise tests: https://raw.githubusercontent.com/SoloAk21/kise/main/test/parser_test.dart
- Kise parser: https://raw.githubusercontent.com/SoloAk21/kise/main/lib/core/sms/parser.dart
- Kise providers: https://raw.githubusercontent.com/SoloAk21/kise/main/lib/core/sms/providers.dart
- yinebebt fixtures: https://raw.githubusercontent.com/yinebebt/expense-tracker/main/src/app/parsing/fixtures/fictional-sms.ts
- yinebebt rules: https://raw.githubusercontent.com/yinebebt/expense-tracker/main/src/app/parsing/rules.ts
- Finance-Dashboard PRs: https://github.com/b02872626-ctrl/Finance-Dashboard/pull/18 and https://github.com/b02872626-ctrl/Finance-Dashboard/pull/16
- cheki receipt guide: https://cheki.et/guides/ethiopian-bank-receipt-formats
- cheki dev.to article: https://dev.to/cheki/how-to-check-a-bank-receipt-online-in-ethiopia-cbe-telebirr-boa-dashen-awash-and-more-2pk2

All of these were accessed 2026-12-17. The fixtures carry dates in 2026, which suggests they were written in 2026, but the file dates themselves are unknown.

## M-PESA Ethiopia (Safaricom Ethiopia): message types, English and Amharic

### Takeaway
English M-PESA Ethiopia SMS follow a "Dear <NAME>, you have <verb> <amt> Birr ..." pattern, ending with "Transaction number ..." and "Your current M-PESA balance is ...". Amharic versions use "ውድ <NAME>፣ ... ብር ... ልከዋል/ገዝተዋል/ተቀብለዋል።" and put the reference, fee and balance in separate sentences. I found fixture-quality samples (not confirmed real) for these types: send, buy airtime, buy a Safaricom bundle, receive from CBE (bank B2C), and cashback. I found no English or Amharic samples for withdrawing at an agent, depositing at an agent, transferring to a bank, pay bill, or reversal.

### Cited Findings

**Sender IDs.** Kise normalises sender IDs to lower case and removes spaces and dashes; its list is `['mpesa', 'mpesaet']`, so it matches "M-PESA", "MPESA" and "MPESAET" — [Kise providers.dart](https://raw.githubusercontent.com/SoloAk21/kise/main/lib/core/sms/providers.dart). yinebebt uses `'M-PESA'` and says its sender IDs are "best guesses until checked against real SMS" — [yinebebt rules.ts](https://raw.githubusercontent.com/yinebebt/expense-tracker/main/src/app/parsing/rules.ts).

**English formats the user already had (real SMS; listed here for completeness):**
- Received: `Dear <NAME>, you have received 1,100.00 Birr from ... on 15/12/26 at 12:37 PM. Transaction number is <TXN_ID>. Your current M-PESA balance is ... Birr.`
- Sent: `... you have sent 90.63 Birr to <NAME> <PHONE> on ... Transaction number <TXN_ID>. Transaction fee 0.00 Birr.`
- Merchant / till: `... you have paid 460.00 Birr to 50045 - London Cafe on ...`
- Source: the user's own examples (no URL).

**Send to a person, Amharic** (test fixture; Kise says it is modelled on real wording). In the actual SMS this is probably one message; the test shows three strings:
- `Dear <NAME>, 100.00 ብር ለ <NAME> 251711***123 በ 12/12/2026 ላይ ልከዋል።`
- `የገንዘብ ዝውውር መለያ ቁጥር <TXN_ID> ነው። የአገልግሎት ክፍያ 1.00 ብር ነው።`
- `አሁን ያልዎት የM-PESA ቀሪ ሒሳብ 900.00 ብር ነው።`
- Source: [Kise parser_test.dart](https://raw.githubusercontent.com/SoloAk21/kise/main/test/parser_test.dart). Notice the mix: the greeting is in English ("Dear") but the body is in Amharic.

**Send to a person, Amharic, another variant** (fixture marked fictional, "approximation"):
- `ውድ <NAME>፣ 50.00 ብር ለ251711000000 በ 9/9/26 በ9:00 PM ላይ ልከዋል።`
- Source: [yinebebt fixtures](https://raw.githubusercontent.com/yinebebt/expense-tracker/main/src/app/parsing/fixtures/fictional-sms.ts).

**Received from a bank (CBE B2C), Amharic** (fixture, fictional; the text is cut off):
- `ውድ <NAME>፣ 600.00 ብር ከ Commercial Bank Of Ethiopia-B2C …`
- The rules comment describes the full shape as `600.00 ብር ከ Commercial Bank Of Ethiopia-B2C ፟- ከ … ተቀብለዋል`. This means bank-to-wallet credits name the sender bank as "<Bank Name>-B2C".
- Sources: [yinebebt fixtures](https://raw.githubusercontent.com/yinebebt/expense-tracker/main/src/app/parsing/fixtures/fictional-sms.ts); [yinebebt rules.ts](https://raw.githubusercontent.com/yinebebt/expense-tracker/main/src/app/parsing/rules.ts).

**Airtime for your own phone, Amharic** (fixture, fictional):
- `ውድ <NAME>፣ የ5.00 ብር የአየር ሰዓት ለራስዎ ስልክ በ4/10/26 5:41 AM ላይ ገዝተዋል።`
- An advertisement follows it in the same SMS.
- Source: [yinebebt fixtures](https://raw.githubusercontent.com/yinebebt/expense-tracker/main/src/app/parsing/fixtures/fictional-sms.ts).

**Safaricom bundle ("package"), Amharic** (fixture, fictional):
- `ውድ <NAME>፣ የ1,000.00 ብር የሳፋሪኮም ጥቅል ለ 251711000000 በ6/10/26 በ5:31 PM ላይ ገዝተዋል።`
- Source: [yinebebt fixtures](https://raw.githubusercontent.com/yinebebt/expense-tracker/main/src/app/parsing/fixtures/fictional-sms.ts).

**Cashback after paying (credit), Amharic** (fixture, fictional):
- `እንኳን ደስ አለዎት፣ በM-PESA በኩል ስለከፈሉ 10.00 ብር ተመላሽ ገንዘብ ተቀብለዋል።`
- Source: [yinebebt fixtures](https://raw.githubusercontent.com/yinebebt/expense-tracker/main/src/app/parsing/fixtures/fictional-sms.ts).

**Not a transaction: Errif (እርፍ) overdraft loan reminder** (fixture, fictional; cut off):
- `አንድ ቀን ብቻ ነው የቀረው! የ እርፍ/Errif 200.00 ብር ብድርዎን ዛሬ ይክፈሉ…`
- yinebebt treats Errif reminders and limit notices as promotions, not transactions.
- Source: [yinebebt fixtures and rules](https://raw.githubusercontent.com/yinebebt/expense-tracker/main/src/app/parsing/rules.ts).

**Suspect: a Kenya-style "Confirmed." format** (fixture, fictional):
- `<TXN_ID> Confirmed. ETB 150.00 sent to <NAME> 2517****8812 on 21/10/26 at 7:00 PM.`
- This contradicts the "Dear <NAME>, you have sent … Birr" format the user has from real SMS. It looks like the Kenyan M-PESA template with "ETB" swapped in. Do not rely on it unless a real SMS confirms it.
- Source: [yinebebt fixtures](https://raw.githubusercontent.com/yinebebt/expense-tracker/main/src/app/parsing/fixtures/fictional-sms.ts).

**Regexes, reconstructed from regex** (yinebebt, M-PESA rules, with `AMOUNT = \b(?:ETB|Birr|Br)\.?\s?(?<amount>\d[\d,]*(?:\.\d{1,2})?)`, after the code rewrites ብር to ETB):
- Airtime or bundle: `AMOUNT\s*(?:የአየር ሰዓት|የሳፋሪኮም ጥቅል)[^።]*?ገዝተዋል`
- Other purchase: `AMOUNT[^።]*?ገዝተዋል`
- Send: `AMOUNT\s+ለ\s?[^።]*?ልከዋል`
- Cashback: `AMOUNT\s+ተመላሽ ገንዘብ ተቀብለዋል`
- Source: [yinebebt rules.ts](https://raw.githubusercontent.com/yinebebt/expense-tracker/main/src/app/parsing/rules.ts).

**Regexes, reconstructed from regex** (Kise):
- Amount: `$_num\s*ብር\s*(?:ለ|ከ)` (ለ = to, ከ = from)
- Counterparty: `ብር ለ\s*([^\d*]{2,60}?)\s+[\d*]{5,}`
- Amharic balance: `ቀሪ ሒሳብ(?:ዎ)?(?: ዎ)?\s*$_num`
- Reference: `transaction (?:number|no\.?|id) is\s*:?\s*([A-Z0-9]{6,})`
- Source: [Kise parser.dart](https://raw.githubusercontent.com/SoloAk21/kise/main/lib/core/sms/parser.dart).

**Receipt link and transaction ID format:**
- Receipt link: `https://m-pesabusiness.safaricom.et/api/receipt/getReceipt?trxNo={REFERENCE}`. cheki labels this beta and says it has not yet seen a real M-PESA receipt — [cheki guide](https://cheki.et/guides/ethiopian-bank-receipt-formats).
- Transaction ID: "usually two letters and six or more digits, like SE12345678" — [cheki dev.to](https://dev.to/cheki/how-to-check-a-bank-receipt-online-in-ethiopia-cbe-telebirr-boa-dashen-awash-and-more-2pk2).
- These two sources are vague about the ID format. The Kise fixture ID `UIO6P2QVDY` is 10 alphanumeric characters, so `[A-Z0-9]{8,12}` is the safer match.

### Inferences
- **Verb keys.** English: received / sent / paid. Amharic: ተቀብለዋል (received), ልከዋል (sent), ከፍለዋል (paid; Kise lists it as a debit word), ገዝተዋል (bought: airtime or bundle).
- **Dates.** Both `d/m/yy` and `dd/mm/yyyy` appear, and time is 12-hour with AM/PM. Allow 1–2 digit day and month, and 2 or 4 digit years.
- **Agent deposit and withdrawal** probably reuse "received … from <AGENT>" and "withdrawn"-type wording. This is unverified.

### Gaps
I found no sample, real or fixture, for these M-PESA Ethiopia types:
- withdraw at agent
- deposit at agent
- transfer from M-PESA to a bank
- pay bill (English "paid … to pay bill for" appears only as a generic Kise counterparty regex, `paid (?:ETB )?[\d,.]+ (?:ETB )?to (?:pay bill for )?([^.]{2,60}?) on`, not tied to M-PESA)
- received from telebirr
- reversal
- Amharic merchant payment
- English airtime purchase

The official Safaricom Ethiopia FAQ and terms pages (https://m-pesa.safaricom.et/faqs) contain no SMS wording.

## Awash Bank (incl. Awash Birr wallet): debit and credit wording

### Takeaway
Awash uses several message styles. The wallet or app style is "You have sent ETB … To (<ACCT>) - <NAME> by Transaction ID: …", with a separate "charge- … VAT- … Your Available Balance is ETB …" part. Received money looks like "you have received <amt> from Awash Bank-<NAME>". Account alerts look like "Dear Customer, ETB … has been deposited to your account …". I found no Amharic Awash samples and no message clearly marked as Awash Birr.

### Cited Findings

**Sender IDs.** Kise: `['awash', 'awashbank']`, matched by prefix so that "AwashBankSC" also matches — [Kise providers.dart](https://raw.githubusercontent.com/SoloAk21/kise/main/lib/core/sms/providers.dart). Kise tests use the senders `Awash`, `Awash Bank` and `AwashBank`. yinebebt: `'AwashBank', 'Awash'` — [yinebebt rules.ts](https://raw.githubusercontent.com/yinebebt/expense-tracker/main/src/app/parsing/rules.ts).

**Wallet or app send, with charge and VAT** (test fixture modelled on real wording; sender `Awash`):
- `You have sent ETB 1,400 To (0134xxx500) - <NAME> by Transaction ID: <TXN_ID>`
- `charge- 1.00 VAT- 0.15 Date 2026-01-12 22:18:07 . Your Available Balance is ETB 2,100.00`
- Kise names this test "Awash wallet send with charge and VAT", so it may be the Awash Birr or app format.
- Counterparty regex: `To \([^)]*\) - ([^.]{2,60}?) by`, commented `// Awash wallet` — [Kise parser.dart](https://raw.githubusercontent.com/SoloAk21/kise/main/lib/core/sms/parser.dart).
- Source: [Kise parser_test.dart](https://raw.githubusercontent.com/SoloAk21/kise/main/test/parser_test.dart).

**Received** (test fixture; sender `AwashBank`):
- `Dear <NAME>, you have received 50.00 from Awash Bank-<NAME>.Thank You!`
- There is no space after "<NAME>." in the fixture, and no currency word.
- Source: [Kise parser_test.dart](https://raw.githubusercontent.com/SoloAk21/kise/main/test/parser_test.dart).

**Deposit to account** (test fixture):
- `Dear Customer, ETB 300.00 has been deposited to your account 0132***00.`
- Source: [Kise parser_test.dart](https://raw.githubusercontent.com/SoloAk21/kise/main/test/parser_test.dart).

**Debit with currency after the amount** (fixture, fictional; cut off):
- `Dear customer, your account 0134****01 has been debited with 2,300.00 ETB to <MERCHANT> on 20/10/2026.`
- Source: [yinebebt fixtures](https://raw.githubusercontent.com/yinebebt/expense-tracker/main/src/app/parsing/fixtures/fictional-sms.ts).
- A separate source says Awash amounts come with a currency suffix such as "1800 ETB" — [links.et Awash docs](https://links.et/docs/providers/awash) (seen in a search snippet only).

**Shapes reported from about 557 real SMS** (fragments only):
- "You have sent ETB …"
- "you have received … from Awash Bank-NAME"
- "ETB -2930.75" (a negative-amount form)
- Source: [Finance-Dashboard PR #18](https://github.com/b02872626-ctrl/Finance-Dashboard/pull/18).

**Other shape labels** from the same project, with no text given:
- school fees (with and without charges)
- "Your Account … credited"
- transferred to other bank
- Awash water bill and Awash electric bill
- Source: [Finance-Dashboard PR #16](https://github.com/b02872626-ctrl/Finance-Dashboard/pull/16).

**Receipt link and transaction ID format:**
- Awash sends a share link by SMS after every transaction: `https://awashpay.awashbank.com:8225/-{TX_ID_BASE36}-{COUNTER_BASE36}`.
- Transaction ID from 2026: YYMMDDHHMM plus a 5-digit sequence, e.g. 260607112200001.
- Before 2026: hex-like, e.g. E3BF28E4B8C1.
- The Awash Birr app package is `com.sc.awashpay` ("AwashBirr Pro"), but no separate SMS format is given.
- Source: [cheki guide](https://cheki.et/guides/ethiopian-bank-receipt-formats).

### Inferences
- Awash has at least two families of messages. Core-banking alerts use "Dear Customer, … your account … debited/credited/deposited". App or wallet transfers use "You have sent ETB … To (acct) - NAME by Transaction ID: …" plus a charge/VAT/balance part and probably the awashpay link.
- The template should allow the currency before or after the amount, and amounts with no currency at all ("received 50.00 from").

### Gaps
- No Amharic Awash SMS found.
- No message explicitly sent by the Awash Birr wallet (its sender ID is also unknown).
- No ATM, POS or bill-payment texts in full.
- The "Your Account … credited" shape is only a label in a PR.

## Dashen Bank (incl. Amole / Dashen SuperApp): debit and credit wording

### Takeaway
Two Dashen shapes are supported by fixtures, and real-data reports back up the debit one:
- "Dear Customer, your Account '<ACCT>' has been debited with ETB .90 to <PAYEE> on 12-Dec-2026." followed by "Your current balance is ETB …". The ".90" form, with no leading zero, is confirmed from real SMS.
- A compact form: "Acc <ACCT> Amt 2,500.00 Birr Cr on 12-Dec-2026. Bal: ETB …"

I found no Amole or Amharic samples.

### Cited Findings

**Sender IDs.** Kise: `['dashen', 'dashenbank', 'dbsuperapp']` — [Kise providers.dart](https://raw.githubusercontent.com/SoloAk21/kise/main/lib/core/sms/providers.dart). yinebebt: `'DashenBank', 'Dashen'` — [yinebebt rules.ts](https://raw.githubusercontent.com/yinebebt/expense-tracker/main/src/app/parsing/rules.ts).

**Debit** (test fixture; sender `Dashen`):
- `Dear Customer, your Account '5*****21' has been debited with ETB .90 to Ethio telecom on 12-Dec-2026.`
- `Your current balance is ETB 1,234.10.`
- The account number is in single quotes, and the amount can lack a leading zero.
- Source: [Kise parser_test.dart](https://raw.githubusercontent.com/SoloAk21/kise/main/test/parser_test.dart).
- The "debited with ETB .90" shape is independently reported among real SMS that a parser had been dropping — [Finance-Dashboard PR #18](https://github.com/b02872626-ctrl/Finance-Dashboard/pull/18).

**Compact credit** (test fixture):
- `Acc 01*****1234 Amt 2,500.00 Birr Cr on 12-Dec-2026. Bal: ETB 9,000.00`
- Source: [Kise parser_test.dart](https://raw.githubusercontent.com/SoloAk21/kise/main/test/parser_test.dart).

**Amount-first credit** (fixture, fictional; cut off):
- `ETB 8,000.00 has been credited to your account 50***12 from <NAME> on 20-10-2026.`
- Source: [yinebebt fixtures](https://raw.githubusercontent.com/yinebebt/expense-tracker/main/src/app/parsing/fixtures/fictional-sms.ts).

**Other Dashen shapes** (labels only): "withdrawn, and check payment in and out" — [Finance-Dashboard PR #16](https://github.com/b02872626-ctrl/Finance-Dashboard/pull/16).

**Receipt link:**
- `https://receipts.dashenbanksc.com/receipt/{REFERENCE}`, where the reference is the 16-character FT Ref, e.g. `B22WDTI00SAMPLE1`.
- App references starting with "WDTI…" or "OBTI…" also exist.
- Sources: [cheki guide](https://cheki.et/guides/ethiopian-bank-receipt-formats); [cheki dev.to](https://dev.to/cheki/how-to-check-a-bank-receipt-online-in-ethiopia-cbe-telebirr-boa-dashen-awash-and-more-2pk2).

### Inferences
- The amount regex must accept `\.\d+`. Kise's `_num = (-?\d[\d,]*(?:\.\d+)?|\.\d+)` does this.
- Dates use `dd-Mon-yyyy`, with `dd-mm-yyyy` in one fictional fixture.
- "Cr" and "Dr" abbreviations mark direction in the compact form.

### Gaps
- No Amole wallet SMS found, in any language.
- No Amharic Dashen SMS.
- No ATM or POS text.
- The "dbsuperapp" sender ID is listed but no message from it was found.

## Bank of Abyssinia (incl. Apollo / BoA mobile): current and older formats, other types

### Takeaway
The current English format is "Dear <NAME>, your account <ACCT> was debited/credited with ETB <amt>…", followed by "Available Balance: ETB …" and either "Ref FT…" or a cs.bankofabyssinia.com slip link. Fee messages (the monthly mobile banking maintenance fee) follow the same pattern with "for the …". Amharic forms use "ውድ ደንበኛችን … ብር … ወጪ ተደርጓል / ገቢ ተደርጓዋል". I found no ATM or POS samples.

### Cited Findings

**Sender IDs.** Kise: `['boa', 'abyssinia', 'bankofabyssinia', 'boabank']` — [Kise providers.dart](https://raw.githubusercontent.com/SoloAk21/kise/main/lib/core/sms/providers.dart). yinebebt: `'BOA', 'Abyssinia', 'BankofAbyssinia'`; its fixtures use both `BoA` and `BOA` — [yinebebt rules.ts](https://raw.githubusercontent.com/yinebebt/expense-tracker/main/src/app/parsing/rules.ts).

**Credit, format the user already had (real SMS):**
- `Dear <NAME>, your account 2*****09 was credited with ETB 1,500.00 by <NAME>. Available Balance: ETB ... Receipt: https://cs.bankofabyssinia.com/slip/?trx=FT...`
- Source: the user's own example (no URL).

**Debit with a Ref instead of a receipt link** (test fixture modelled on real wording; sender `BoA`):
- `Dear <NAME>, your account 2*93 was debited with ETB 300.00. Available Balance: ETB 113,349.37 Ref <TXN_ID FT…>`
- Source: [Kise parser_test.dart](https://raw.githubusercontent.com/SoloAk21/kise/main/test/parser_test.dart).

**Fee: mobile banking monthly maintenance** (fixture, fictional; cut off):
- `Dear <NAME>, your account 1*****23 was debited with ETB 5.75 for the Mobile Banking Monthly Maintenance Fee,`
- The rules comment gives more of it: "debited with ETB 9.99 for the Mobile Banking Monthly Maintenance Fee, including …"
- Regex: `\bdebited with\s+AMOUNT\s+for the\b`, with party `/\bfor the (?<party>[^,.]+)/i`
- Sources: [yinebebt fixtures](https://raw.githubusercontent.com/yinebebt/expense-tracker/main/src/app/parsing/fixtures/fictional-sms.ts); [yinebebt rules.ts](https://raw.githubusercontent.com/yinebebt/expense-tracker/main/src/app/parsing/rules.ts).

**Debit, Amharic** (fixture, fictional; cut off; note the double space):
- `ውድ ደንበኛችን  ከሂሳብ ቁጥርዎ 1*23 ብር 1,250.00 ወጪ ተደርጓል።`
- Source: [yinebebt fixtures](https://raw.githubusercontent.com/yinebebt/expense-tracker/main/src/app/parsing/fixtures/fictional-sms.ts).

**Credit, Amharic** (fixture, fictional; cut off):
- `ውድ ደንበኛችን  ወደ ሂሳብ ቁጥርዎ 1*23 ከ <NAME>  ብር 750.00 ገቢ ተደርጓዋል።`
- The rules file notes that BOA spells this verb both ተደርጓል and ተደርጓዋል — [yinebebt rules.ts](https://raw.githubusercontent.com/yinebebt/expense-tracker/main/src/app/parsing/rules.ts).

**Possibly older or alternative English forms** (fixtures, fictional, "approximations"; sender `BoA`):
- `Dear Customer, your account 12****345 has been debited with ETB 780.00 for Merchant Payment to <MERCHANT>…`
- `Dear Customer, your account 12****345 has been credited with ETB 3,500.00 from <NAME> on 18-Oct-2026 09:02.`
- Reversal: `Dear Customer, ETB 780.00 has been reversed to your account 12****345 for transaction Ref: <TXN_ID>.`
- Source: [yinebebt fixtures](https://raw.githubusercontent.com/yinebebt/expense-tracker/main/src/app/parsing/fixtures/fictional-sms.ts).
- These use "has been … from" rather than the "was … by" the user sees in real SMS. Treat them as unverified.

**Non-transactions to ignore:**
- Real BoA SMS include "Link your Fayda: <url>" and the "ያልታሰበ ሲሳይ" promotion — [Finance-Dashboard PR #18](https://github.com/b02872626-ctrl/Finance-Dashboard/pull/18).
- Fixture promotions, both fictional: "Win up to ETB 100,000 in the BoA Apollo savings lottery! … -Bank of Abyssinia" and the loan ad "ብድር ተገኝቷል! ውድ ደንበኛችን የሞባይል ባንኪንግ መተግበሪያችንን በመጠቀም…" — [yinebebt fixtures](https://raw.githubusercontent.com/yinebebt/expense-tracker/main/src/app/parsing/fixtures/fictional-sms.ts).

**Receipt link and transaction ID format:**
- Slip link: `https://cs.bankofabyssinia.com/slip/?trx=FT26SAMPLE0712345`, i.e. the FT reference followed by the last 5 digits of the account — [cheki dev.to](https://dev.to/cheki/how-to-check-a-bank-receipt-online-in-ethiopia-cbe-telebirr-boa-dashen-awash-and-more-2pk2).
- Lookup API: `https://cs.bankofabyssinia.com/api/onlineSlip/getDetails/?id={REFERENCE}{LAST_5_DIGITS}` — [cheki guide](https://cheki.et/guides/ethiopian-bank-receipt-formats).
- Kise reference regex: `\b(FT[A-Z0-9]{8,})\b` — [Kise parser.dart](https://raw.githubusercontent.com/SoloAk21/kise/main/lib/core/sms/parser.dart).

### Inferences
- Use one BoA English regex that accepts "was|has been" with "debited|credited|reversed", "with ETB <amt>", and an optional "by|from <NAME>" or "for the <PURPOSE>". After that, match "Available Balance: ETB <amt>" and either "Ref FT…" or "Receipt: https://cs.bankofabyssinia.com/slip/?trx=FT…".
- For Amharic BoA, key on ወጪ ተደርጓ(ዋ)?ል (debit) and ገቢ ተደርጓ(ዋ)?ል (credit). Expect double spaces.

### Gaps
- No ATM, POS, transfer-to-wallet (telebirr / M-PESA), or Apollo-specific transaction SMS found.
- No dated "older" BoA formats could be confirmed.
- There were no Reddit, forum or YouTube posts quoting real BoA, Dashen, Awash or M-PESA SMS among the searched results.

**Recommended next step:** collect redacted real SMS from users, for example through an in-app "report unparsed SMS" feature. Also review these repos, which may hold more fixtures:
- https://github.com/fitsumhub/Habte-Personal-Finance-Tracker- (Android parsers under app/src/main/java/com/mobile/data/)
- https://github.com/rhematube209-lab/birrx
- https://github.com/alemayehutseganew/cheki-et
- https://github.com/b02872626-ctrl/Finance-Dashboard (AwashWalletParser and related files under app/)
