require "rails_helper"

RSpec.describe "UserPasswords", type: :request do
  # 不正なトークンの場面で「パスワードが変わっていないこと」を確かめるため、先に作っておく
  let!(:company_hr) { create(:user, :company_hr) }

  describe "POST /users/password（Issue #55）" do
    context "登録されているメールアドレスで、再設定を申し込んだ場合" do
      it "再設定のメールが1通送られること" do
        expect {
          post user_password_path, params: { user: { email: company_hr.email } }
        }.to change { ActionMailer::Base.deliveries.size }.by(1)
      end

      it "ログイン画面に移動し、メールで連絡する旨が表示されること" do
        post user_password_path, params: { user: { email: company_hr.email } }
        expect(response).to redirect_to(new_user_session_path)
        expect(flash[:notice]).to eq("パスワードの再設定について数分以内にメールでご連絡いたします。")
      end
    end
  end

  describe "PUT /users/password（Issue #55）" do
    context "メールのトークンで、規則に合う新しいパスワードを設定した場合" do
      before do
        token = company_hr.send_reset_password_instructions
        put user_password_path, params: {
          user: { reset_password_token: token, password: "newpass123", password_confirmation: "newpass123" }
        }
      end

      it "操作メニューに移動し、「パスワードが正しく変更されました。」が表示されること" do
        expect(response).to redirect_to(company_users_dashboard_path)
        expect(flash[:notice]).to eq("パスワードが正しく変更されました。")
      end

      it "新しいパスワードに変わっていること" do
        expect(company_hr.reload.valid_password?("newpass123")).to be true
      end
    end

    context "トークンが不正な場合" do
      before do
        put user_password_path, params: {
          user: { reset_password_token: "invalid_token", password: "newpass123", password_confirmation: "newpass123" }
        }
      end

      it "パスワードの設定画面のまま、エラーになること" do
        expect(response).to have_http_status(:unprocessable_content)
      end

      it "パスワードが変わっていないこと" do
        expect(company_hr.reload.valid_password?("password123")).to be true
      end
    end
  end
end
