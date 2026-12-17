import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/features/cellular/sms_otp.dart';

void main() {
  test('extractOtpCode finds verification codes locally', () {
    expect(extractOtpCode('【中国联通】您的验证码是 123456，5 分钟内有效'), '123456');
    expect(extractOtpCode('Your verification code: 9876'), '9876');
    expect(extractOtpCode('OTP 12345678'), '12345678');
    expect(extractOtpCode('您的登录码 654321'), '654321');
    expect(extractOtpCode('验证码 123456'), '123456');
    expect(extractOtpCode('余额提醒 10086 元'), isNull);
    expect(extractOtpCode(''), isNull);
  });
}
