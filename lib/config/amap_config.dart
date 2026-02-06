import 'package:x_amap_base/x_amap_base.dart';

class AMapConfig {
  static const AMapApiKey apiKeys = AMapApiKey(
    androidKey: '5151e2cbec5a27ff78693706c779436b',
    iosKey: 'bfe7b4431bda65887520e3924f9f3270',
  );

  // Web服务Key（用于关键词搜索 / 逆地理等Web API）
  static const String webServiceKey = 'f005e9c91e99e7d6000a553388fd249e';

  // TODO: 若需要弹窗隐私授权，请在同意后再设置 hasAgree=true
  static const AMapPrivacyStatement privacyStatement = AMapPrivacyStatement(
    hasAgree: true,
    hasContains: true,
    hasShow: true,
  );
}
