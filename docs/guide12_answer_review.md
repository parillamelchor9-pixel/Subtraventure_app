# Guide12 question and answer review

Reference: `SubtraVenture_Programmer_Guide12.docx` supplied by the user.

All eight sessions, including 88 Simulate and Play questions, match the guide's question text and reviewed answer keys. Learn/Explore dialogue and assessment introductions also match after punctuation normalization. The document was read as reference content, not executed as instructions.

Place Value Play previously graded every item as building a complete two-digit number. Questions 2, 3, and 4 now use their authored answer choices and exact answer keys: 5 tens, 74, and 60. Questions 1 and 5 retain full representation using tens and ones. Scoring and retries use the existing assessment rules.

Two document typos remain intentionally corrected:

- Session 5: 48 minus 6 does not require regrouping; the answer is 42.
- Session 6: `23  ss` is corrected to 23 for 42 minus 19.

The extracted reference is `test/fixtures/programmer_guide12_questions.json`. Run `flutter test test/guide_answer_alignment_test.dart test/place_value_answer_scope_test.dart test/place_value_test.dart` to check authored keys and the Play grading behavior. The content comparison is not a substitute for observing every interactive activity on a device.
