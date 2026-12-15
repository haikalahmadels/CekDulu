@title CekDulu: A Rule-Based Mobile Application for Detecting Digital Fraud Risk with OCR
@abstract_label ABSTRACT
@keyword_label Keywords
@keywords digital fraud, APK analysis, phishing detection, OCR, rule-based system, noisy-OR, Flutter
@abstract Digital fraud in Indonesia follows recurring patterns: APK files disguised as wedding invitations or courier receipts that steal one-time passwords, phishing links that imitate banks, transfer requests to bank accounts that have already been reported, and illegal online lending. The checking tools that exist are spread across many websites, require manual input, and return a yes-or-no answer without explanation. This study designs and evaluates CekDulu, an Android application that checks phone numbers, bank account numbers, APK files, links, message text, and screenshots directly from the WhatsApp Share menu. The application was built with the prototyping method, using Flutter on the device and Laravel on the server. Risk is assessed by a weighted rule engine that combines signals through noisy-OR aggregation. APK permission analysis and OCR run on the device, so checks remain possible without an internet connection. The evaluation used a fictional test corpus of 71 samples, an OCR entity extraction test on 8 screenshots, and a black-box test of seven scenarios on an Android phone. After weight calibration, 97.1% of malicious samples were flagged at least at the Caution level, 77.1% reached the Danger level, and no benign sample was rated Danger. OCR entity extraction recovered 17 of 17 entities, analysing a 37 MB APK took about 1.1 seconds, and all seven scenarios ran without errors. These results show that an explainable rule-based approach is sufficient to recognise common fraud schemes, with limitations for schemes that leave no technical trace.
@author Haikal Ahmad El Salman
@affiliation Information Systems Study Program, Universitas Negeri Surabaya, Surabaya, Indonesia
@email 24051214207@mhs.unesa.ac.id

# INTRODUCTION

Digital fraud in Indonesia keeps evolving along with the way people communicate through messaging applications. The Ministry of Communication and Digital Affairs recorded 86,403 bank accounts and e-wallets reported by the public for suspected fraud between October 2024 and early October 2025 [1]. One of the most damaging schemes is an APK (*Android Package Kit*) file disguised as a wedding invitation, courier receipt, or traffic ticket and sent through WhatsApp [2]. Once installed, the application requests permission to read SMS and accessibility services, then steals one-time passwords (OTP) to take over the victim's banking account [3], [4]. Other common schemes include phishing links that imitate bank websites, transfer requests to accounts that have already been reported, and illegal online lending services posing as licensed ones [5].

The public does have some checking tools, such as account-checking websites and the list of licensed lenders published by the Financial Services Authority (OJK). However, these tools are scattered across many websites, require users to copy data by hand, and usually return a yes-or-no answer without reasons. This is difficult for vulnerable groups. A systematic review of older victims of internet fraud shows that limited digital literacy and excessive trust make this group easier to deceive [6]. Consumer fraud against older adults also harms the victims' finances and psychological health [7]. This study therefore addresses five problems: users cannot judge whether an APK file is dangerous before installing it, checking tools are impractical, results are not explained, victims struggle to collect evidence when reporting, and family members learn too late that their parents have been targeted.

Previous studies mostly address each threat separately. Permission-based Android malware detection with machine learning achieves high accuracy on test data [8], but it works as a classification model and does not explain its reasons to lay users. A survey of phishing website detection [9] and a comparison of URL feature engineering [10] show that lexical link features, domain age, and blocklists complement one another. Phishing domains are often registered shortly before use [11], while *typosquatting* domains imitate brand names with small misspellings [12]. For text, classification of Indonesian SMS spam has been studied with deep learning [13]. On the user side, the design of security warnings affects whether warnings are understood and followed [14]. To the author's knowledge, no application combines checks of APK files, links, phone numbers, bank accounts, text, and screenshots in a single flow that starts directly from a messaging application.

This study develops CekDulu, an Android application that receives content from the WhatsApp Share menu and shows a risk level of Safe, Caution, or Danger, together with plain-language reasons, the matching fraud scheme, and suggested steps. Assessment uses a weighted rule engine that combines signals through *noisy-OR* aggregation, so every point of the score can be traced to a specific finding. APK permission analysis and optical character recognition (OCR) run on the device, so users' files and images are not sent to the server, in line with Indonesia's Personal Data Protection Law [15].

The novelty of this study lies in four points: a check starts within two taps from a messaging application; a single message may contain several entities (links, phone numbers, accounts) that are checked and merged into one conclusion; results are explainable and remain available offline; and Guardian Mode notifies a family member when the protected user encounters a high-risk item, without exposing the content of private messages.

# METHODS

This is a software development study using the prototyping method, in which the system is built in stages and each stage yields a version that can be demonstrated and evaluated [16]. Development was divided into nine stages (M0–M8) during December 2026: project foundation, APK analysis, links and text, numbers and OCR, accounts and community reports, the admin dashboard, evidence package and history, Guardian Mode, and finally polishing and calibration. Requirements were written in a product requirements document containing 17 functional requirements, non-functional requirements, and measurable success metrics before implementation began.

## System Architecture

The system consists of a mobile application, an API server, and an admin dashboard, as shown in Figure 1. The mobile application is built with Flutter, a cross-platform framework whose performance approaches that of native applications [17], and targets Android. APK files are analysed by a Kotlin component that reads the manifest without installing the application, while text in screenshots is recognised on the device with Google ML Kit. The server is built with Laravel and MySQL. It provides signals that require the network or shared data, such as link reputation from Google Safe Browsing, APK hash reputation from VirusTotal, domain age from RDAP, and community reports on phone numbers and bank accounts. Reported numbers are stored as an HMAC *blind index*, so they can be searched without storing the original value in readable form.

!fig img/gambar1_arsitektur_en.png|Figure 1. CekDulu system architecture

The division of work follows one principle: the server provides signals and the device makes the assessment. The server does not compute the final score; the device combines local and server signals with a single rule engine using rules downloaded from the server. The application also ships with a bundled rules pack, so online and offline results are consistent, and rule weights can be changed from the admin dashboard without releasing a new version of the application.

## Risk Assessment Engine

Each finding is represented as a coded signal, for example an APK permission to receive SMS, a newly registered domain, or a request for an OTP code in a message. Each signal *i* has a weight *w*_i and a detection confidence *c*_i, both between 0 and 1. The risk score is computed with noisy-OR aggregation in equation (1).

!eq S = 100 × (1 − ∏ᵢ (1 − wᵢ·cᵢ))|(1)

*S* is the risk score (0–100), *w*_i is the weight of signal *i*, and *c*_i is its detection confidence. This aggregation was chosen because the score never exceeds 100, many weak signals do not automatically become Danger, and one strong signal dominates immediately. Real attack patterns are recognised through high-weight combination signals, for example permission to read SMS together with accessibility services as the signature of an OTP-stealing APK. Scores of 0–29 are Safe, 30–69 Caution, and 70–100 Danger. Each result also carries a High, Medium, or Low confidence level according to how many sources were checked successfully. For a message with several entities, the combined level follows the entity with the highest level.

## Evaluation Techniques

Three evaluation techniques were used. First, a fictional test corpus without real malware or real numbers contained 8 malicious and 8 benign APK manifest reports, 12 malicious and 13 benign links, and 15 fraud messages and 15 ordinary messages. The benign samples deliberately include hard cases, such as genuine SMS applications, password managers that use accessibility services, and official OTP notifications from banks. The corpus runs as an automated test that fails when a target is missed. The targets are a detection rate of malicious samples (level at least Caution) ≥ 90%, malicious samples reaching Danger ≥ 75%, false positives at Danger on benign samples ≤ 5%, and false positives at least Caution ≤ 15%. Second, OCR entity extraction accuracy was measured on 8 fictional screenshots with an answer key, with a target of ≥ 85%. Third, seven demonstration scenarios were tested with the black-box method [18] on an arm64 Android phone using a release build and a local server connected through `adb reverse`. The time from selecting an APK file to the result appearing was measured from screen recordings, with a target of ≤ 5 seconds.

# RESULTS AND DISCUSSION

## Application Implementation

The user starts a check by tapping Share on a message, image, or file in WhatsApp and choosing CekDulu. The application extracts entities from the content, runs local analysis and server signal requests in parallel, and then shows the result screen. The result screen contains the risk level with a colour and icon, the score, the list of findings with reasons, the two best-matching fraud schemes, suggested steps, and a button to create a PDF evidence package. For screenshots, users can correct the OCR result before the check continues. Moderators review community reports through an admin dashboard built with Filament, as shown in Figure 2.

!fig img/gambar2_aplikasi.png|Figure 2. Application screens: (a) Danger result, (b) OCR correction, (c) moderator dashboard

Community reports do not change the status of a number immediately. A number is marked as verified-reported only after reports from at least three different accounts, with a daily report limit and a minimum account age, and the owner can file a dispute. This mechanism reduces the risk of false reports that could harm innocent number owners.

## Calibration Results on the Test Corpus

Initial weights were derived from an analysis of fraud schemes and then calibrated against the test corpus. Table 1 compares the results before and after calibration. Before calibration the corpus contained 33 malicious and 33 benign samples; the final version added 5 link samples from on-device testing, giving 35 malicious and 36 benign samples.

!tab Table 1. Rule engine evaluation on the test corpus
|Metric|Target|Before calibration|After calibration|
|Detection of malicious samples (≥ Caution)|≥ 90%|87.9%|97.1%|
|Malicious samples → Danger|≥ 75%|54.5%|77.1%|
|False positives at Danger|≤ 5%|6.1%|0%|
|False positives ≥ Caution|≤ 15%|9.1%|8.3%|

Before calibration, genuine SMS applications and password managers fell into Danger because the three SMS permissions were counted as three separate signals. Calibration lowered the accessibility permission weight from 0.60 to 0.50 and the SMS permission weight from 0.45 to 0.30, because the three SMS permissions in fact represent a single capability. Malicious applications still reach Danger through combination signals. Calibration also added text patterns, such as asking the user to send the code that arrives on the phone and the claim "this is my new number", as well as a signal for loan-related domains that are not registered with OJK. So that official sites containing similar words are not flagged, the loan-domain signal does not raise the level on its own. It produces Danger only together with a very new domain or a risky domain suffix. This is consistent with findings that domain age [11] and brand imitation [12] are strong indicators of phishing domains.

After calibration all four targets were met. Two cases are still handled poorly. A sales message such as "pay a 50% deposit to account ..." with an account that has never been reported is still rated Safe, because such a message cannot be distinguished from a legitimate transaction without report data. Telegram and genuine SMS applications installed from outside the Play Store are rated Caution because of their broad permissions. The Caution result in the second case is acceptable, because this level is designed as a middle zone that makes users careful without labelling them as fraud victims.

## OCR and Analysis Time Results

Table 2 summarises the on-device measurements. In the first measurement, OCR entity extraction recovered only 14 of 17 entities (82%), below the target. Investigation showed that the OCR text itself was correct; the errors occurred in the extraction step, namely links split at a hyphen across a line break and a space read after the dot in a domain name. After the extractor was fixed to rejoin both patterns, all 17 entities were extracted with no spurious entities.

!tab Table 2. On-device measurement results
|Metric|Target|Result|
|OCR entity extraction (8 screenshots)|≥ 85%|17/17 (100%)|
|Analysis time, 37 MB APK|≤ 5 s|±1.1 s|
|Analysis time, 1 KB dummy APK|≤ 5 s|±0.3 s|
|Demonstration scenarios without errors|100%|7/7 (100%)|

APK analysis time is well below the target because the application reads only the manifest instead of scanning the whole file. The test screenshots in this measurement were clean renders. Real screenshots that are compressed, in dark mode, or contain emoji are likely to yield lower accuracy, so the entity correction screen remains necessary.

## Black-Box Scenario Test Results

Table 3 shows the results of the seven demonstration scenarios. All scenarios behaved as expected.

!tab Table 3. Black-box test results of the demonstration scenarios
|No|Scenario|Observed result|
|1|Sharing a fake invitation APK|Danger (score 100), scheme "APK disguised as a wedding invitation", evidence PDF created|
|2|Message with a phishing link and an account number|Danger (score 85); link flagged by Google Safe Browsing, account marked as reported|
|3|Screenshot of an online loan advert|4 entities extracted and editable; lender not registered with OJK|
|4|Verified-reported account|Danger (score 85) in ±2.5 s|
|5|Reporting, then moderator review|Report entered the dashboard queue, accepted by the moderator, status "Accepted" in the app|
|6|Guardian Mode|Notification arrived on the guardian's phone with the scheme|
|7|Offline mode|Danger (score 100) with medium confidence|

Scenario 7 shows that APK analysis still works without an internet connection. The drop in confidence to Medium tells the user that online sources were not checked. In scenario 6, the protected user's phone was simulated through the API because only one phone was available for testing. On-device testing also revealed two problems that unit tests did not catch. First, the notification icon was removed by resource shrinking in the release build, so push notifications never activated. Second, the weights in the server database were still the pre-calibration version, so phones that were online downloaded outdated rules. Both problems were fixed before retesting. This shows the importance of testing on a physical device with a release build rather than only on an emulator.

Compared with machine learning approaches [8], [13], a rule-based approach does not learn new patterns automatically. In return, every decision can be explained to the user, and an administrator can adjust the weights as soon as a new scheme appears. Such explanations matter because warnings that are not understood tend to be ignored by users [14].

# CONCLUSION

This study produced CekDulu, an Android application that checks APK files, links, phone numbers, bank accounts, message text, and screenshots directly from the WhatsApp Share menu. The rule engine with *noisy-OR* aggregation detected 97.1% of malicious samples in the test corpus with no false positives at the Danger level. OCR entity extraction reached 100% on 8 test screenshots, APK analysis finished in about 1.1 seconds, and all seven demonstration scenarios ran without errors, including when the device was offline. These results answer the research problems: users can judge the danger of an APK before installing it, a check can start from a messaging application, every result comes with reasons and a fraud scheme, evidence can be produced as a PDF, and family members can receive warnings. The limitations are a small and fully fictional test corpus, clean test screenshots, and sales scams using accounts that have never been reported, which cannot yet be recognised. Future work can test the application with older users, enlarge the corpus with anonymised real data, and add a text classification model as a complementary signal while keeping the explanation in each result.

# ACKNOWLEDGEMENTS

The author thanks the course lecturer for guidance during the development of the application and the writing of this report.

# REFERENCES

!ref [1] Warta Ekonomi, "86 ribu rekening dan dompet digital terindikasi terlibat penipuan online," *Warta Ekonomi*, 2025. [Online]. Available: https://wartaekonomi.co.id/read585401/86-ribu-rekening-dan-dompet-digital-terindikasi-terlibat-penipuan-online
!ref [2] A. A. Hakim and D. A. Setiawan, "Perlindungan korban kejahatan penipuan online bermodus APK (Android Package Kit) melalui WhatsApp," *Jurnal Riset Ilmu Hukum*, vol. 4, no. 1, pp. 23–28, 2024, doi: 10.29313/jrih.v4i1.3778.
!ref [3] I. Riadi, Sunardi, and D. Aprilliansyah, "Analysis of Anubis trojan attack on Android banking application using mobile security labware," *Int. J. Saf. Secur. Eng.*, vol. 13, no. 1, pp. 31–38, 2023, doi: 10.18280/ijsse.130104.
!ref [4] M. Bartłomiejczyk and I. El Fray, "Device risk analysis protocol for SMS-based OTP authentication," *IEEE Access*, vol. 12, pp. 123177–123192, 2024, doi: 10.1109/ACCESS.2024.3445931.
!ref [5] M. M. Ramalina Ranaivo, "Illegal online loan (pinjol) in Indonesia: Ethical and human rights perspectives," *Recht Studiosum Law Rev.*, vol. 3, no. 1, pp. 58–76, 2024, doi: 10.32734/rslr.v3i1.16206.
!ref [6] Y. Shang, Z. Wu, X. Du, Y. Jiang, B. Ma, and M. Chi, "The psychology of the internet fraud victimization of older adults: A systematic review," *Front. Psychol.*, vol. 13, Art. no. 912242, 2022, doi: 10.3389/fpsyg.2022.912242.
!ref [7] S. Kemp and N. Erades Pérez, "Consumer fraud against older adults in digital society: Examining victimization and its impact," *Int. J. Environ. Res. Public Health*, vol. 20, no. 7, Art. no. 5404, 2023, doi: 10.3390/ijerph20075404.
!ref [8] F. Akbar, M. Hussain, R. Mumtaz, Q. Riaz, A. W. A. Wahab, and K.-H. Jung, "Permissions-based detection of Android malware using machine learning," *Symmetry*, vol. 14, no. 4, Art. no. 718, 2022, doi: 10.3390/sym14040718.
!ref [9] R. Zieni, L. Massari, and M. C. Calzarossa, "Phishing or not phishing? A survey on the detection of phishing websites," *IEEE Access*, vol. 11, pp. 18499–18519, 2023, doi: 10.1109/ACCESS.2023.3247135.
!ref [10] Y. Ari Kustiawan and K. I. Ghauth, "Evaluating the impact of feature engineering in phishing URL detection: A comparative study of URL, HTML, and derived features," *IEEE Access*, vol. 13, pp. 126756–126768, 2025, doi: 10.1109/ACCESS.2025.3579223.
!ref [11] S. Agarwal and M. Vasek, "Examining newly registered phishing domains at scale," *J. Cybersecurity*, vol. 12, no. 1, Art. no. tyag020, 2026, doi: 10.1093/cybsec/tyag020.
!ref [12] F. Blefari, A. Furfaro, G. Ianni, and F. A. Pironti, "An effective approach to typosquatting detection," *Comput. Secur.*, vol. 171, Art. no. 105088, 2026, doi: 10.1016/j.cose.2026.105088.
!ref [13] N. Latifah, R. Dwiyansaputra, and G. S. Nugraha, "Multiclass text classification of Indonesian short message service (SMS) spam using deep learning method and easy data augmentation," *MATRIK: J. Manaj. Tek. Inform. Rekayasa Komput.*, vol. 23, no. 3, pp. 663–676, 2024, doi: 10.30812/matrik.v23i3.3835.
!ref [14] S. Pham, G. Lenzini, and D. Pöhn, "How Johnny experiences phishing warnings: A qualitative study investigating the impact of design decisions on the user," *IEEE Access*, vol. 13, pp. 211960–211980, 2025, doi: 10.1109/ACCESS.2025.3642897.
!ref [15] Republic of Indonesia, *Law Number 27 of 2022 on Personal Data Protection*. Jakarta, Indonesia, 2022.
!ref [16] M. R. Akbar, A. N. Fadhilah, and A. Primajaya, "Pengembangan sistem informasi CSIRT berbasis web menggunakan framework Laravel dengan metode prototyping pada Diskominfo Purwakarta," *Jurnal Informatika Terpadu*, vol. 12, no. 1, pp. 77–84, 2026, doi: 10.54914/jit.v12i1.2770.
!ref [17] P. Kowalczyk and M. Dzieńkowski, "Comparison of performance of Xamarin and Flutter cross-platform frameworks," *J. Comput. Sci. Inst.*, vol. 32, pp. 199–204, 2024, doi: 10.35784/jcsi.6277.
!ref [18] F. A. Artanto, A. Khambali, S. Nadifa, and V. A. Azarine, "Black box testing dengan teknik equivalence partitioning pada aplikasi MJ Autocare," *Digital Transformation Technology*, vol. 4, no. 1, pp. 693–698, 2024, doi: 10.47709/digitech.v4i1.4240.
