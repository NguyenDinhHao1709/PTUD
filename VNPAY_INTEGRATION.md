# Hướng dẫn tích hợp thanh toán VNPAY (Node.js)

Để tích hợp cổng thanh toán VNPAY vào dự án, bạn cần thực hiện các bước sau:

## 1. Đăng ký tài khoản Sandbox (Môi trường kiểm thử)
- Truy cập [VNPAY Sandbox](https://sandbox.vnpayment.vn/devreg/) để đăng ký tài khoản.
- Sau khi đăng ký, bạn sẽ nhận được email chứa thông tin cấu hình:
  - **vnp_TmnCode**: Mã website của bạn tại VNPAY.
  - **vnp_HashSecret**: Chuỗi bí mật để tạo chữ ký bảo mật.
  - **vnp_Url**: URL thanh toán của VNPAY (Sandbox: `https://sandbox.vnpayment.vn/paymentv2/vpcpay.html`).

## 2. Cài đặt thư viện cần thiết
Bạn cần cài đặt thư viện `qs` để xử lý query string và `moment` để định dạng ngày tháng (tùy chọn, nhưng khuyến khích).
```bash
npm install qs moment crypto
```

## 3. Cấu hình VNPAY
Tạo file `config/vnpay.js` (hoặc thêm vào `config/default.json`):

```javascript
module.exports = {
  vnp_TmnCode: "YOUR_TMN_CODE", // Thay bằng mã của bạn
  vnp_HashSecret: "YOUR_HASH_SECRET", // Thay bằng secret của bạn
  vnp_Url: "https://sandbox.vnpayment.vn/paymentv2/vpcpay.html",
  vnp_ReturnUrl: "http://localhost:5000/api/hocphi/vnpay_return" // URL nhận kết quả trả về
};
```

## 4. Tạo URL thanh toán (Backend)
Trong `HocPhiController.js`, cập nhật hàm `payTuition` để xử lý khi phương thức là `VNPAY`.

```javascript
const moment = require('moment');
const qs = require('qs');
const crypto = require('crypto');
const vnpayConfig = require('../config/vnpay'); // File cấu hình ở bước 3

// ... trong hàm payTuition ...
if (phuongThuc === 'VNPAY') {
    process.env.TZ = 'Asia/Ho_Chi_Minh';
    
    let date = new Date();
    let createDate = moment(date).format('YYYYMMDDHHmmss');
    
    let ipAddr = req.headers['x-forwarded-for'] ||
        req.connection.remoteAddress ||
        req.socket.remoteAddress ||
        req.connection.socket.remoteAddress;

    let tmnCode = vnpayConfig.vnp_TmnCode;
    let secretKey = vnpayConfig.vnp_HashSecret;
    let vnpUrl = vnpayConfig.vnp_Url;
    let returnUrl = vnpayConfig.vnp_ReturnUrl;
    let orderId = moment(date).format('DDHHmmss'); // Mã đơn hàng (nên là unique)
    let amount = soTien;
    let bankCode = ''; // Để trống nếu muốn user chọn ngân hàng tại VNPAY
    
    let locale = 'vn';
    let currCode = 'VND';
    
    let vnp_Params = {};
    vnp_Params['vnp_Version'] = '2.1.0';
    vnp_Params['vnp_Command'] = 'pay';
    vnp_Params['vnp_TmnCode'] = tmnCode;
    vnp_Params['vnp_Locale'] = locale;
    vnp_Params['vnp_CurrCode'] = currCode;
    vnp_Params['vnp_TxnRef'] = orderId;
    vnp_Params['vnp_OrderInfo'] = 'Thanh toan hoc phi:' + orderId;
    vnp_Params['vnp_OrderType'] = 'other';
    vnp_Params['vnp_Amount'] = amount * 100; // VNPAY tính đơn vị là đồng * 100
    vnp_Params['vnp_ReturnUrl'] = returnUrl;
    vnp_Params['vnp_IpAddr'] = ipAddr;
    vnp_Params['vnp_CreateDate'] = createDate;
    if(bankCode !== null && bankCode !== ''){
        vnp_Params['vnp_BankCode'] = bankCode;
    }

    // Sắp xếp tham số để tạo chữ ký
    vnp_Params = sortObject(vnp_Params);

    let signData = qs.stringify(vnp_Params, { encode: false });
    let hmac = crypto.createHmac("sha512", secretKey);
    let signed = hmac.update(new Buffer(signData, 'utf-8')).digest("hex"); 
    vnp_Params['vnp_SecureHash'] = signed;
    vnpUrl += '?' + qs.stringify(vnp_Params, { encode: false });

    // Trả về URL cho frontend để redirect
    return res.json({ success: true, paymentUrl: vnpUrl });
}

// Hàm sắp xếp tham số (bắt buộc của VNPAY)
function sortObject(obj) {
	let sorted = {};
	let str = [];
	let key;
	for (key in obj){
		if (obj.hasOwnProperty(key)) {
		str.push(encodeURIComponent(key));
		}
	}
	str.sort();
    for (key = 0; key < str.length; key++) {
        sorted[str[key]] = encodeURIComponent(obj[str[key]]).replace(/%20/g, "+");
    }
    return sorted;
}
```

## 5. Xử lý kết quả trả về (Return URL)
Tạo route và controller để xử lý khi VNPAY redirect về `vnp_ReturnUrl`.

```javascript
// Trong HocPhiController.js
vnpayReturn: async (req, res) => {
    let vnp_Params = req.query;
    let secureHash = vnp_Params['vnp_SecureHash'];

    delete vnp_Params['vnp_SecureHash'];
    delete vnp_Params['vnp_SecureHashType'];

    vnp_Params = sortObject(vnp_Params);

    let tmnCode = vnpayConfig.vnp_TmnCode;
    let secretKey = vnpayConfig.vnp_HashSecret;

    let signData = qs.stringify(vnp_Params, { encode: false });
    let hmac = crypto.createHmac("sha512", secretKey);
    let signed = hmac.update(new Buffer(signData, 'utf-8')).digest("hex");

    if(secureHash === signed){
        // Kiểm tra xem dữ liệu trong db có hợp lệ hay không và thông báo kết quả
        // Cập nhật trạng thái đơn hàng trong DB là 'Đã đóng'
        const responseCode = vnp_Params['vnp_ResponseCode'];
        if (responseCode === '00') {
             // Thanh toán thành công
             // Gọi Model để update trạng thái học phí
             res.render('pages/payment_success', {code: vnp_Params['vnp_TxnRef']});
        } else {
             // Thanh toán thất bại
             res.render('pages/payment_error');
        }
    } else {
        res.render('pages/payment_error', {message: 'Chữ ký không hợp lệ'});
    }
}
```

## 6. Cập nhật Frontend
Trong `public/js/HocPhi.js`, khi nhận được `paymentUrl` từ server, hãy chuyển hướng người dùng:

```javascript
// ...
const data = await res.json();
if (data.success) {
    if (data.paymentUrl) {
        window.location.href = data.paymentUrl; // Chuyển hướng sang VNPAY
    } else {
        alert(data.message);
        // Reload trang hoặc cập nhật UI
    }
}
// ...
```
