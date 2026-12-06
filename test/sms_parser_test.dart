import 'package:flutter_test/flutter_test.dart';

import 'package:biewangna/data/models.dart';
import 'package:biewangna/data/sms_parser.dart';

void main() {
  test('解析无单号的取件短信（真实例子）', () {
    const body = '【中通快递】包裹已到小董新南四街五羊本田路口弯进来，请凭1-4-30047领取。';
    final parsed = SmsParser.parse(body);

    expect(parsed, isNotNull);
    expect(parsed!.company, '中通快递');
    expect(parsed.companyCode, 'ZT');
    expect(parsed.identifierType, IdentifierType.pickupCode);
    expect(parsed.number, '1-4-30047');
    expect(parsed.pickupCode, '1-4-30047');
    expect(parsed.pickupLocation, '小董新南四街五羊本田路口弯进来');
    expect(parsed.status, ParcelStatus.awaitingPickup);
    expect(parsed.dedupKey, 'P:ZT:1-4-30047');

    final timeline = SmsParser.buildTimeline(parsed);
    expect(timeline[0].title, '已签收');
    expect(timeline[0].isFuture, isTrue);
    expect(timeline[1].title, '待取件');
    expect(timeline[1].isFuture, isFalse);
  });

  test('解析带运单号的派送短信', () {
    const body = '【顺丰速运】您的快件SF1378294056123正在派送，请保持电话畅通';
    final parsed = SmsParser.parse(body);

    expect(parsed, isNotNull);
    expect(parsed!.identifierType, IdentifierType.tracking);
    expect(parsed.number, 'SF1378294056123');
    expect(parsed.status, ParcelStatus.delivering);
    expect(parsed.dedupKey, 'T:SF1378294056123');
  });

  test('同一取件码重复短信得到相同去重键', () {
    const body = '【中通快递】包裹已到小董新南四街五羊本田路口弯进来，请凭1-4-30047领取。';
    final a = SmsParser.parse(body)!;
    final b = SmsParser.parse(body)!;
    expect(a.dedupKey, b.dedupKey);
  });

  test('没有单号也没有取件码时用正文指纹去重', () {
    const body = '【圆通速递】您的包裹已到网点，请尽快领取';
    final parsed = SmsParser.parse(body);
    expect(parsed, isNotNull);
    expect(parsed!.identifierType, IdentifierType.fingerprint);
    expect(parsed.dedupKey.startsWith('F:'), isTrue);
  });

  test('普通短信不会被误识别', () {
    expect(SmsParser.parse('妈妈：记得吃饭'), isNull);
  });

  test('丰巢柜书名号取件码与快递柜地址', () {
    const body = '【丰巢】请凭取件码『57276710』至昆嵛新城60号楼东丰巢快递柜取邮政包裹/平邮的包裹。';
    final parsed = SmsParser.parse(body);

    expect(parsed, isNotNull);
    // 正文明确提到「邮政包裹」，真实快递公司优先于柜机品牌。
    expect(parsed!.company, 'EMS');
    expect(parsed.pickupCode, '57276710');
    expect(parsed.pickupLocation, contains('昆嵛新城60号楼东丰巢快递柜'));
    expect(parsed.status, ParcelStatus.awaitingPickup);
    expect(parsed.dedupKey, 'P:EMS:57276710');
  });

  test('一条短信多个取件码拆成多个包裹', () {
    const body = '【极兔速递】您有2个包裹在极兔快递，取货码20756、67985';
    final parsed = SmsParser.parseAll(body);

    expect(parsed.length, 2);
    expect(parsed[0].pickupCode, '20756');
    expect(parsed[1].pickupCode, '67985');
    expect(parsed[0].dedupKey, 'P:JT:20756');
    expect(parsed[1].dedupKey, 'P:JT:67985');
    expect(parsed[0].status, ParcelStatus.awaitingPickup);
  });

  test('驿站代签收保管仍是待取件，不是已签收', () {
    const body = '【欢猫驿站】您的包裹因超时未取，已由门店帮您代签收保管，请凭1-3-2392到南苑九公寓尽快领取';
    final parsed = SmsParser.parse(body);

    expect(parsed, isNotNull);
    expect(parsed!.status, ParcelStatus.awaitingPickup);
    expect(parsed.pickupCode, '1-3-2392');
  });

  test('超时未取提醒不判成异常', () {
    const body = '【XX驿站】您的快递已到站，取件码A1-2345，3日内未取将退回';
    final parsed = SmsParser.parse(body);

    expect(parsed, isNotNull);
    expect(parsed!.pickupCode, 'A1-2345');
    expect(parsed.status, ParcelStatus.awaitingPickup);
  });

  test('菜鸟驿站签名下识别正文里的中通', () {
    const body = '【菜鸟驿站】您的中通包裹已到北京市朝阳区三三大道2栋102室店，请20:00前凭1-3-9884取件';
    final parsed = SmsParser.parse(body);

    expect(parsed, isNotNull);
    expect(parsed!.company, '中通快递');
    expect(parsed.pickupCode, '1-3-9884');
    expect(parsed.pickupLocation, contains('北京市朝阳区三三大道2栋102室店'));
  });

  test('京东带时限的取件短信', () {
    const body = '【京东物流】您的京东快递包裹已到北京市朝阳区三三大道2栋102室店，请20:00前凭4-2-8411取件，详询1587528327';
    final parsed = SmsParser.parse(body);

    expect(parsed, isNotNull);
    expect(parsed!.company, '京东物流');
    expect(parsed.pickupCode, '4-2-8411');
    expect(parsed.identifierType, IdentifierType.pickupCode);
  });

  test('显式标注的短运单号', () {
    const body = '【XX物流】您的20231205订单已出库，快递单号YT123456，预计3日内送达。';
    final parsed = SmsParser.parse(body);

    expect(parsed, isNotNull);
    expect(parsed!.number, 'YT123456');
    expect(parsed.identifierType, IdentifierType.tracking);
    expect(parsed.dedupKey, 'T:YT123456');
  });

  test('长数字取件码不会被当成运单号', () {
    const body = '【XX快递】您的取件码是:123456789，请及时到XX取件。';
    final parsed = SmsParser.parse(body);

    expect(parsed, isNotNull);
    expect(parsed!.identifierType, IdentifierType.pickupCode);
    expect(parsed.number, '123456789');
    expect(parsed.dedupKey, 'P:OTHER:123456789');
  });

  test('运单后六位和手机号不会被当成单号', () {
    const body = '[丰巢]凭取件码68953562至丰巢柜领取，运单后六位563648，如有问题详询13812345678';
    final parsed = SmsParser.parse(body);

    expect(parsed, isNotNull);
    expect(parsed!.pickupCode, '68953562');
    expect(parsed.identifierType, IdentifierType.pickupCode);
    expect(parsed.number, '68953562');
  });

  test('快递到达转运中心不算待取件', () {
    const body = '【中通快递】快件已到达【上海青浦转运中心】，运输中';
    final parsed = SmsParser.parse(body);

    expect(parsed, isNotNull);
    expect(parsed!.status, ParcelStatus.transit);
    expect(parsed.pickupCode, isNull);
  });

  test('邮政 EM 与 EJ 两种单号格式', () {
    final a = SmsParser.parse('【EMS】您寄往上海的快件EM277477401CS于09月06号14:46分已签收。');
    final b = SmsParser.parse('【中国邮政】您的重要文件EJ7820812345将于今日15:30前送达，签收需出示身份证件');

    expect(a, isNotNull);
    expect(a!.number, 'EM277477401CS');
    expect(a.status, ParcelStatus.signed);
    expect(b, isNotNull);
    expect(b!.number, 'EJ7820812345');
  });

  test('营销类快递短信被忽略', () {
    expect(
      SmsParser.parse('【韵达】您好，您今年累计收件超20件，为您寄苏泊尔豆浆机一台'),
      isNull,
    );
  });
}
