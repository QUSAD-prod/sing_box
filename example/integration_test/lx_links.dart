// Links of the sing-box-lx e2e servers (server/xray.json and
// server/awg_server.json, started by server/run_e2e_server.sh with XRAY_BIN
// and SING_BOX_LX_BIN). Shared by lx_e2e_test.dart (emulator) and the
// plugin's test/config/lx_servers_test.dart (host). Test keys only.

/// The page every server rewrites to the local HTTP server.
const lxProbeUrl = 'http://203.0.113.80:18080/probe.txt';

const _uuid = 'b831381d-6324-4d53-ad4f-8cda48b30811';
const _realityPublicKey = '_IeXlrQkGa2ehIBGhF-C4I6N70k4tCGkF148uvwQJHw';

/// `xray vlessenc` ML-KEM-768 client value of the :10089 server.
const lxVlessEncryption =
    'mlkem768x25519plus.native.0rtt.0vt7nIJCvCoBT6yjigZaliGxEmoLrjBlfkUZQ9dqJZF2glh5hEQMtkoDwQu-7JKCNwSDfpGAYMgU5qWKsOGbTsW-zeVWb4SJRhCo0QQvUuMEVosMmcy4jkkliWQd3OY-ccl7RkUmRAGJ77OONzsxPfc7vZx_YbTMcvh4wEJTytKaQvpBZwZWG-TDb8FRK8Ue7KfIOWyBIuQ7dkKnCNRBSKxVxYSic4c04GMIIdZM0ykQaHtG_tubOstabDerPAUeL7XFQ4CqNGSatoaw_ueH7sqUGBxzZ7Wxo4NLQohhl1InbhO-njqAd0Yc-UO6NZDCl_OntTdfwzkHWmUaPNA2NxqXheuQ6tCDEPbOwvU9y0EqlwYJ51CLlEsDsTOqGxhftLSvCzKmn_LMtzt7QcVdLJqz-0cgMoZ6ykFD-oUQJsRXT9SRNTG8h7shg_WC1MKl1bFHrsdIqrZcsPjBmmSE6OimVHe78Javt4DBIGgfmsM1gQnBiMG-l6cSu4IHWjBS6CbKO4E9rzS_WYHGLvljT6V_4siXbeFyApAuZoGxoDV9hYFYvKBj55g8-rwivbkdeByMaRkat5AkLqQg9gyTUUatAgbKiikHdMGsULFNLoanxMMT3QMkK5mPKkLOdWuDVLJ7zqYtKLDKCZEVpVlt-SGgYakX2oYrYgl5LpkzkmRBPVOLUlQwEpkKVOBmlwWiraB6HRMB27oAXeehFfwXfcZFXFdKAuU4yoExdFESweEjYqUTBXlncCpdEyaYstDMttCmlEYseUFMhpm5DGbP_6afMvKDPjVL0DwbNXY1uLEjXNiPRoA2lbkL4dssq_RH1EHBANmWsHVWrOvFjVsBZxIf48RDauJrAbHJzvtNkCGS5ClywlpvD_k0z0W90XLN7UsJzXu2izWEbuc6kmE-6cETsJh9zjmvfqt3Txa6L4o5GHWMwHRdIomUkMeaWSqjQggdEXK-sgAJjswapcixtjBbSFUylGtbzhsreTmE8rZHP-pUo7XCYSoPqTGjCsQbgaa6fodGkjp7EwqndeFP2kcTxNaaKeObAhIBuHIG56x8ZruCTbifKyYmvOx1maWi1LUwm1MZaqif15utvTsDFMY94eVp0ztgD0EeVVkD8rpNXwE2tIKByRBcMdwRMGkWewR3hXBzjpAc6pW86BUhMldOBuRZwOIIaoLIWgKqFfheMGdEX7dZO8QtlgqQphdJCSEitvy5-WIZfPFylOS1JOBqUUmH9SBb6Vlh45dURelRvoB2kKyfrXGw0MGeXyGsvsA-SmbMcOIo8fCTVVpGSuDK7eA455SWulYMJHxzBbJUbzxbyCuq0Tyut0SmjqxehqShV_XHc6K8MwQLQMFvZtNlmkp4APMH4Ha3rQcVfgZLEfRthxMgnBitF4xi04eiCmRJtcckfTa_xwI6U8HJ2LoEHkDNGKYBT4lqecOigCY3LpFpB5s5yOcQoNAm1qkQxSsd4zRm04uysXCQK3Yj3BDCk1gYK8uVViNVm1CRgAG9_VzP5Lk0Fft1nDgHmSB1AG6ZTmFUcOCtCMd9jw2siqHLOnruuX31kYNKIOZW6ek';

/// The AmneziaWG 3 server :51830 as an awg-quick `.conf` (header
/// protection, so s1-s4 >= 12).
String lxAwg3Conf(String host) =>
    '''
[Interface]
PrivateKey = UKHTohowezK0tPiHmkE4tcsJn5G31XcbVem8uEki/0I=
Address = 10.13.0.2/32
MTU = 1280
Jc = 4
Jmin = 40
Jmax = 70
S1 = 15
S2 = 20
S3 = 30
S4 = 12
H1 = 1
H2 = 2
H3 = 3
H4 = 4
HeaderProtectionKey = UMwGaHnpTvlRsF9yO/KUzDfiZZiictXSyZpzXv0HiF4=

[Peer]
PublicKey = nTBQAvrgMUumc892aG7nYbkqmI3FTOTbnSlyuqgeEhI=
Endpoint = $host:51830
AllowedIPs = 0.0.0.0/0
PersistentKeepalive = 25
''';

/// Name -> share link (or `.conf` text) of every lx e2e server on [host].
Map<String, String> lxServerLinks(String host) => {
  for (final mode in ['packet-up', 'stream-up', 'stream-one'])
    'XHTTP $mode':
        'vless://$_uuid@$host:10087?type=xhttp&path=%2Fxhttp&mode=$mode'
        '#XHTTP%20$mode',
  'XHTTP REALITY':
      'vless://$_uuid@$host:10088?type=xhttp&path=%2Fxr&security=reality'
      '&sni=www.microsoft.com&fp=chrome&pbk=$_realityPublicKey&sid=0123abcd'
      '#XHTTP%20REALITY',
  'VLESS encryption':
      'vless://$_uuid@$host:10089?type=tcp'
      '&encryption=${Uri.encodeComponent(lxVlessEncryption)}#VLESS%20PQ',
  'AmneziaWG 3 .conf': lxAwg3Conf(host),
  'AmneziaWG 2 link':
      'wireguard://${Uri.encodeComponent('6Ldaa0+E2wVLNuUgwc6ytKlqr9vGFm41mOQ8Y0c1/3Q=')}'
      '@$host:51831'
      '?publickey=${Uri.encodeComponent('gDy6yVQUrGW6APyBy1TCECsps/46iHOP6CuIqoKanEY=')}'
      '&address=10.14.0.2/32&mtu=1280&keepalive=25'
      '&jc=3&jmin=50&jmax=100&s1=20&s2=25'
      '&h1=100000-200000&h2=300000-400000&h3=500000-600000&h4=700000-800000'
      '&i1=${Uri.encodeComponent('<b 0x000100002112a442><r 12>')}'
      '#AmneziaWG%202',
};
