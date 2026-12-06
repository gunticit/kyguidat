import 'package:flutter/material.dart';
import '../../../core/config/api_config.dart';
import '../../../core/security/safe_url_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/khodat_card.dart';

enum LegalDocumentType { privacy, terms, accountDeletion }

/// Offline-capable Legal & Policy viewer ensuring reviewers and users never hit dead legal links.
class LegalDocumentScreen extends StatelessWidget {
  final LegalDocumentType type;

  const LegalDocumentScreen({super.key, required this.type});

  String get _title => switch (type) {
        LegalDocumentType.privacy => 'Chính sách bảo mật',
        LegalDocumentType.terms => 'Điều khoản & Quy tắc cộng đồng',
        LegalDocumentType.accountDeletion => 'Chính sách xóa tài khoản',
      };

  String get _webUrl => switch (type) {
        LegalDocumentType.privacy => ApiConfig.privacyPolicyUrl,
        LegalDocumentType.terms => ApiConfig.termsOfServiceUrl,
        LegalDocumentType.accountDeletion => ApiConfig.deleteAccountInfoUrl,
      };

  List<(String, String)> get _sections => switch (type) {
        LegalDocumentType.privacy => const [
            (
              '1. Dữ liệu chúng tôi thu thập',
              'Khi bạn tạo tài khoản hoặc đăng tin ký gửi trên Khodat.com, chúng tôi chỉ thu thập các thông tin cần thiết để cung cấp dịch vụ: Họ tên, Email, Số điện thoại liên hệ, Ảnh đại diện và thông tin bất động sản (tiêu đề, địa chỉ, giá bán, hình ảnh) do bạn chủ động cung cấp.'
            ),
            (
              '2. Mục đích sử dụng & Bảo mật',
              'Dữ liệu được dùng để xác thực tài khoản, kiểm duyệt tin ký gửi, kết nối người mua/người bán và hỗ trợ khách hàng. Toàn bộ kết nối mạng được mã hóa HTTPS (TLS) và mã thông báo đăng nhập được lưu bằng phần cứng bảo mật (Android Keystore / iOS Keychain).'
            ),
            (
              '3. Không theo dõi quảng cáo bên thứ ba',
              'Khodat.com KHÔNG thu thập mã nhận dạng quảng cáo (IDFA/AAID), KHÔNG theo dõi người dùng xuyên ứng dụng và KHÔNG bán dữ liệu cá nhân cho bên thứ ba.'
            ),
            (
              '4. Quyền truy cập Camera & Thư viện ảnh',
              'Ứng dụng chỉ yêu cầu quyền Camera/Ảnh khi bạn chủ động chụp hoặc chọn hình bất động sản và ảnh đại diện. Bạn có thể từ chối hoặc thu hồi quyền bất cứ lúc nào trong phần Cài đặt thiết bị.'
            ),
            (
              '5. Quyền chỉnh sửa & Xóa dữ liệu',
              'Bạn có thể chỉnh sửa thông tin cá nhân hoặc xóa vĩnh viễn tài khoản cùng toàn bộ dữ liệu liên quan ngay trong mục Tài khoản → Xóa tài khoản, hoặc gửi yêu cầu qua ${ApiConfig.supportEmail}.'
            ),
          ],
        LegalDocumentType.terms => const [
            (
              '1. Phạm vi dịch vụ Khodat.com',
              'Khodat.com là nền tảng kết nối ký gửi và tìm kiếm bất động sản minh bạch tại Việt Nam. Người dùng có thể duyệt sàn bất động sản công khai miễn phí mà không cần đăng nhập.'
            ),
            (
              '2. Quy tắc cộng đồng & Nội dung người dùng (UGC)',
              'Khodat.com áp dụng chính sách KHÔNG KHOAN NHƯỢNG đối với nội dung lừa đảo, giả mạo giấy tờ pháp lý, thông tin sai sự thật, ngôn từ thù ghét, quấy rối, spam hoặc bất động sản vi phạm pháp luật Việt Nam.'
            ),
            (
              '3. Kiểm duyệt, Báo cáo & Chặn nội dung',
              'Mọi tin đăng mới đều qua quy trình kiểm duyệt trước khi hiển thị công khai. Người dùng có quyền báo cáo tin vi phạm, ẩn tin hoặc chặn toàn bộ tin từ người bán bất cứ lúc nào trên trang Chi tiết BĐS. Ban quản trị cam kết xem xét và xử lý báo cáo trong vòng 24 giờ.'
            ),
            (
              '4. Trách nhiệm của người đăng tin',
              'Người đăng tin chịu trách nhiệm hoàn toàn về tính chính xác của giá bán, diện tích, tình trạng pháp lý và quyền sở hữu hình ảnh tải lên. Tài khoản vi phạm nhiều lần sẽ bị khóa vĩnh viễn.'
            ),
            (
              '5. Liên hệ Ban quản trị',
              'Đơn vị vận hành: Khodat.com\nĐịa chỉ: ${ApiConfig.companyAddress}\nHotline: ${ApiConfig.supportHotline} • Email: ${ApiConfig.supportEmail}'
            ),
          ],
        LegalDocumentType.accountDeletion => const [
            (
              '1. Cách xóa tài khoản trực tiếp trong ứng dụng',
              'Mở ứng dụng Khodat.com → vào tab Tài khoản → chọn "Xóa tài khoản" → nhập mật khẩu (hoặc gõ XOA nếu đăng nhập mạng xã hội) để xác nhận xóa vĩnh viễn ngay lập tức.'
            ),
            (
              '2. Dữ liệu bị xóa vĩnh viễn',
              'Hồ sơ cá nhân (tên, email, SĐT, ảnh đại diện), toàn bộ tin ký gửi đã đăng, thông tin ví và toàn bộ phiên đăng nhập trên mọi thiết bị sẽ bị xóa/thu hồi ngay lập tức và không thể khôi phục.'
            ),
            (
              '3. Lưu trữ bắt buộc theo pháp luật',
              'Chứng từ thanh toán đối soát kế toán (nếu có phát sinh giao dịch tài chính) có thể được lưu tối thiểu theo quy định pháp luật về kế toán và thuế hiện hành, tách biệt hoàn toàn khỏi tài khoản đã xóa.'
            ),
            (
              '4. Yêu cầu xóa qua Web hoặc Email',
              'Nếu không thể đăng nhập ứng dụng, bạn có thể gửi yêu cầu xóa tài khoản tại ${ApiConfig.deleteAccountInfoUrl} hoặc gửi email đến ${ApiConfig.supportEmail}.'
            ),
          ],
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_title),
        actions: [
          IconButton(
            icon: const Icon(Icons.open_in_new_rounded, size: 20),
            tooltip: 'Mở bản web trên khodat.com',
            onPressed: () => safeLaunchExternalUrl(_webUrl),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          KhodatCard(
            padding: const EdgeInsets.all(16),
            elevated: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _title,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Hiệu lực áp dụng trên ứng dụng Khodat.com & website khodat.com',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
                const Divider(height: 24),
                ..._sections.map(
                  (section) => Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          section.$1,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          section.$2,
                          style: const TextStyle(
                            fontSize: 13.5,
                            height: 1.55,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => safeLaunchExternalUrl(_webUrl),
                    icon: const Icon(Icons.language_rounded, size: 18),
                    label: const Text('Xem bản đầy đủ trên khodat.com'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
