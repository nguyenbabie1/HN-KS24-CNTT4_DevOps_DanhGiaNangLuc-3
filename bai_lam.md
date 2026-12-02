# Bài làm DevOps – ShopLite

Họ tên: Đoàn Trung Nguyên

Mã sinh viên: PTIT-HN-015

Lớp: HN-KS24-CNTT4

Repository: https://github.com/nguyenbabie1/HN-KS24-CNTT4_DevOps_DanhGiaNangLuc-3.git

## Pha 1 (không dùng AI) – tự đánh dấu phần đã push trước mốc 1

- [x] 4.1.1 Git
- [x] 4.1.2 Nginx
- [x] 4.1.3 PostgreSQL
- [x] 4.2.1 Dockerfile
- [x] 4.2.2 docker-compose
- [ ] 4.2.3 CI

## Pha 2 (được dùng AI)

### 4.3.1. Báo cáo sự cố hệ thống `junior/`

| # | Hiện tượng (lỗi gì, xem ở đâu) | Nguyên nhân | Cách sửa | Lệnh kiểm chứng |
|---|---|---|---|---|
| 1 | `docker compose ... up --build` không tìm được thư mục build của API. Xem lỗi ở bước đọc build context. | Compose file nằm trong `junior/`, nên `build: ./app` trỏ tới `junior/app` không tồn tại. | Đổi build context thành `../app`. | `docker compose -f junior/docker-compose.yml config` (context phải kết thúc bằng `/shoplite/app`); `docker compose -f junior/docker-compose.yml build api` |
| 2 | API không kết nối được PostgreSQL, log có lỗi connection refused tới `postgres:5433`. | PostgreSQL trong mạng Compose lắng nghe cổng mặc định `5432`; không có ánh xạ hay cấu hình nào đổi nó thành `5433`. | Đặt `DB_PORT: "5432"`. | `docker compose -f junior/docker-compose.yml logs api`; `curl -fsS http://localhost:8090/actuator/health` |
| 3 | Dù sửa đúng cổng, API vẫn không resolve/kết nối được host `postgres`. | `postgres` chỉ ở mạng `data`, còn `api` ban đầu chỉ ở mạng `backend`; hai container không có mạng chung. | Gắn `api` vào cả `data` và `backend`; giữ gateway chỉ ở `backend`. | `docker compose -f junior/docker-compose.yml config`; `docker compose -f junior/docker-compose.yml exec api getent hosts postgres` |
| 4 | Gateway không truy cập được từ `localhost:8090` dù Nginx chạy. | Compose publish `8090:8080`, trong khi `junior/nginx/default.conf` cấu hình Nginx `listen 80`. | Đổi port gateway thành `8090:80`. File Nginx đã đúng với upstream `api:8080` nên giữ nguyên. | `curl -i http://localhost:8090/api/products` (thực tế trả `HTTP/1.1 200`) |
| 5 | `depends_on` dạng danh sách chỉ bảo đảm thứ tự start; trên volume trống API có thể start khi PostgreSQL còn init rồi lỗi. Hai dịch vụ cũng chưa có trạng thái `healthy`. | Container PostgreSQL đã “running” chưa đồng nghĩa DB đã nhận truy vấn; Compose không có healthcheck để biết readiness. | Thêm healthcheck PostgreSQL bằng truy vấn `SELECT 1`; thêm healthcheck API qua Actuator; đổi `depends_on` của API thành `condition: service_healthy`, và cho gateway chờ API healthy. | `docker compose -p shopliteverify1202 -f junior/docker-compose.yml up -d --build`; `docker compose -p shopliteverify1202 -f junior/docker-compose.yml ps`; `docker inspect --format '{{.RestartCount}} {{.State.Health.Status}}' shopliteverify1202-api-1` (kết quả thực tế: `0 healthy`) |
| 6 | Nếu quên tạo `.env` hoặc thiếu mật khẩu, Compose trước đây thay biến bằng chuỗi rỗng và lỗi chỉ xuất hiện muộn ở PostgreSQL/API. | `${DB_PASSWORD}` không bắt buộc phải có giá trị. | Dùng `${DB_PASSWORD:?Set DB_PASSWORD in junior/.env}` cho cả PostgreSQL và API; tạo file bằng `cp junior/.env.example junior/.env`. | `cp junior/.env.example junior/.env`; `docker compose -f junior/docker-compose.yml config` |

Kết quả kiểm chứng thực tế ngày 02/12/2026:

- `docker compose -f junior/docker-compose.yml ps`: `postgres` và `api` đều `healthy`, gateway publish `0.0.0.0:8090->80`.
- `curl -i http://localhost:8090/api/products`: `HTTP/1.1 200`, nội dung `[]`.
- `curl -i http://localhost:8090/actuator/health`: `HTTP/1.1 200`, JSON có `"status":"UP"` và `"db":{"status":"UP"}`.
- Project kiểm thử dùng volume mới cho kết quả PostgreSQL `healthy` rồi API `healthy`; cả hai có `RestartCount=0`, chứng minh lần khởi động đầu không cần restart API.
- `gradle --no-daemon test`: `BUILD SUCCESSFUL`, 5 tasks executed.

### 4.3.2. Pipeline phát hành `.github/workflows/release.yml`

| # | Hiện tượng | Nguyên nhân | Cách sửa | Lệnh/cách kiểm chứng |
|---|---|---|---|---|
| 1 | Job không được xếp lịch, báo nhãn runner không hợp lệ. | Gõ sai `ubuntu-lastest`. | Sửa thành `ubuntu-latest`. | Push tag `deploy-*`, xem job `Deploy image / image` trên tab Actions. |
| 2 | Bước test báo không tìm thấy `./gradlew`. | Wrapper nằm trong thư mục `app`, nhưng step chạy từ repository root. | Thêm `working-directory: app` cho step Test. | `cd app && ./gradlew test` |
| 3 | Đăng nhập registry thất bại. | Dùng nhầm host `ghcr.com`; GitHub Container Registry là `ghcr.io`. | Đổi registry thành `ghcr.io`. | Xem step `Login GHCR` chạy xanh. |
| 4 | Build không tìm thấy Dockerfile. | Với context `./app`, giá trị `file: Dockerfile` không trỏ đúng file cần dùng. | Đặt rõ `file: ./app/Dockerfile`, giữ `context: ./app`. | Xem step `Build and push` chạy xanh; cục bộ: `docker build -f app/Dockerfile app`. |
| 5 | Push image có thể bị `permission_denied`. | Job chưa cấp quyền ghi GitHub Packages. | Thêm `permissions: contents: read` và `packages: write`. | Xem log push manifest lên GHCR thành công. |
| 6 | Tên owner trong image phải luôn chữ thường và tag phải thuộc lịch sử `main`. | Tên Docker/GHCR cần chuẩn hóa; trigger theo tag chưa tự chứng minh commit nằm trên `main`. | Tạo output image bằng `${GITHUB_REPOSITORY_OWNER,,}`; checkout toàn bộ history và chạy `git merge-base --is-ancestor HEAD origin/main` trước khi build. | `git merge-base --is-ancestor HEAD origin/main`; kiểm tra image `ghcr.io/nguyenbabie1/shoplite-api:${GITHUB_REF_NAME}` trong log. |

Workflow được kích hoạt bởi tag `deploy-*` và push đúng image `ghcr.io/<tài-khoản-chữ-thường>/shoplite-api:<tên-tag>`. Sau lần push đầu tiên, vào **GitHub → Packages → shoplite-api → Package settings → Change visibility → Public**. Kiểm chứng image public:

```bash
docker pull ghcr.io/nguyenbabie1/shoplite-api:deploy-1
docker run --rm -e SPRING_PROFILES_ACTIVE=local -p 8080:8080 \
  ghcr.io/nguyenbabie1/shoplite-api:deploy-1
curl -fsS http://localhost:8080/actuator/health
```

Trước khi tạo/push tag, bảo đảm commit đã có trên `main`:

```bash
git switch main
git push origin main
git tag deploy-1
git push origin deploy-1
```

### 4.3.3. Nhật ký dùng AI

| # | Tôi hỏi AI điều gì | AI gợi ý gì | Tôi giữ / sửa / loại bỏ và vì sao |
|---|---|---|---|
| 1 | Chẩn đoán vì sao stack gateway → API → PostgreSQL không lên ổn định. | Render Compose rồi kiểm tra lần lượt build context, cổng container, mạng dùng chung, port publish và log từng dịch vụ. | **Giữ** vì tìm ra bốn lỗi cấu hình độc lập; kiểm chứng lại bằng `docker compose config`, `ps` và `curl`, không chỉ dựa vào câu trả lời AI. |
| 2 | Làm sao bảo đảm API chỉ start khi PostgreSQL sẵn sàng thật trên volume trống? | Thêm PostgreSQL healthcheck và dùng `depends_on.condition: service_healthy`; healthcheck API nên gọi Actuator để kiểm tra cả DB. | **Sửa** gợi ý `pg_isready` thành truy vấn thật `psql ... SELECT 1`, vì yêu cầu là DB nhận truy vấn thật; thêm `start_period` cho API để tránh đánh dấu lỗi khi JVM đang warm-up. |
| 3 | Có cần sửa Nginx để proxy hai URL không? | Có thể tạo hai `location` riêng hoặc giữ một `location /` chuyển tới `api:8080`. | **Giữ** cấu hình `location /` hiện có và **loại bỏ** hai location riêng vì không cần thiết; lỗi thực tế là mapping `8090:8080`, không phải `proxy_pass`. |
| 4 | Sửa workflow GHCR thế nào để đúng tag, owner chữ thường và quyền push? | Sửa runner/registry, chạy test trong `app`, cấp `packages: write`, chuẩn hóa owner bằng Bash và dùng đúng Dockerfile/context. | **Giữ** sau khi đối chiếu từng đường dẫn với cây thư mục và chạy test cục bộ thành công. Thêm bước kiểm tra tag thuộc `main`, vì trigger `deploy-*` một mình chưa đáp ứng điều kiện đề. |
| 5 | Có nên tự động đổi package GHCR sang public trong workflow không? | Có thể gọi API riêng, nhưng cần quyền/token bổ sung và dễ làm pipeline phụ thuộc quyền quản trị package. | **Loại bỏ** để không nhúng token quyền cao; thực hiện đúng bước thủ công trong Package settings như đề yêu cầu. |
| 6 | Kiểm chứng volume trống có nên xóa volume đang dùng không? | Có thể chạy `docker compose down -v`. | **Loại bỏ** vì có nguy cơ mất dữ liệu; dùng project name riêng `shopliteverify1202` để tạo volume kiểm thử tách biệt. |
