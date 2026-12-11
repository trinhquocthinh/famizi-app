# famizi-app

Ứng dụng famizi: API, worker và web. Tài liệu dự án: `project-docs/famizi/app` (bắt đầu từ `00-INDEX.md`, cách chạy ở `10-setup-and-ops-guide.md`).

## Nhánh

| Nhánh  | Vai trò                                                                                  |
| ------ | ---------------------------------------------------------------------------------------- |
| `main` | phát triển                                                                               |
| `sit`  | push → CI → build image → deploy SIT `https://famizi-sit.toniboy.io.vn`                  |
| `prod` | chỉ chủ dự án merge; production `https://app.famizi.vn` đi qua `homelab-project promote` |

Cấu hình deploy, biến môi trường và secret nằm ở repo private `homelab-cluster` (`projects/famizi/`), không nằm trong repo này.
