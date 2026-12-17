// 短信验证码本地识别（设计草稿 §13.1：仅本地处理，不落盘/不上传）。
String? extractOtpCode(String text) {
  final t = text.trim();
  if (t.isEmpty) return null;
  final withKeyword = RegExp(
    r'(?:验证码|校验码|动态码|verification\s*code|code|otp)[^0-9]{0,16}(\d{4,8})',
    caseSensitive: false,
  ).firstMatch(t);
  if (withKeyword != null) return withKeyword.group(1);
  final standalone = RegExp(r'(?:^|[\s，。,.：:])(\d{6})(?=$|[\s，。,.])')
      .firstMatch(t);
  return standalone?.group(1);
}
