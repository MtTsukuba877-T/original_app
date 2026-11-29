require "rails_helper"

RSpec.describe "UserSessions", type: :request do
  describe "GET /users/sign_in" do
    it "ログイン画面が表示されること" do
      get new_user_session_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("ログイン")
    end
  end

  describe "POST /users/sign_in" do
    context "system_admin として正しい認証情報でログインした場合" do
      let(:user) { create(:user, password: "password123") }

      it "企業一覧画面にリダイレクトすること" do
        post user_session_path, params: {
          user: { email: user.email, password: "password123" }
        }
        expect(response).to redirect_to(companies_path)
      end
    end

    context "企業担当者として正しい認証情報でログインした場合（Issue #55）" do
      let(:company_hr) { create(:user, :company_hr) }

      it "操作メニュー（ダッシュボード）にリダイレクトすること" do
        post user_session_path, params: {
          user: { email: company_hr.email, password: "password123" }
        }
        expect(response).to redirect_to(company_users_dashboard_path)
      end
    end

    context "パスワードが違う場合（Issue #55）" do
      let(:company_hr) { create(:user, :company_hr) }

      before do
        post user_session_path, params: {
          user: { email: company_hr.email, password: "wrong12345" }
        }
      end

      it "ログイン画面のまま、エラーメッセージが表示されること" do
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("Eメールまたはパスワードが違います。")
      end

      it "ログインしていない状態のままであること" do
        get company_users_dashboard_path
        expect(response).to redirect_to(new_user_session_path)
      end
    end

    context "登録されていないメールアドレスの場合（Issue #55）" do
      before do
        post user_session_path, params: {
          user: { email: "not_registered@example.com", password: "password123" }
        }
      end

      it "パスワードが違う場合と同じエラーメッセージが表示されること" do
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("Eメールまたはパスワードが違います。")
      end
    end

    context "招待を承諾していない企業担当者の場合（Issue #55）" do
      let(:company_hr) { create(:user, :company_hr) }

      before do
        company_hr.invite!
        post user_session_path, params: {
          user: { email: company_hr.email, password: "password123" }
        }
      end

      it "正しいパスワードでもログインできないこと" do
        get company_users_dashboard_path
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end

  describe "DELETE /users/sign_out（Issue #55）" do
    context "企業担当者がログアウトした場合" do
      let(:company_hr) { create(:user, :company_hr) }

      before do
        sign_in company_hr
        delete destroy_user_session_path
      end

      it "TOP 画面に移動し、「ログアウトしました。」が表示されること" do
        expect(response).to redirect_to(root_path)
        follow_redirect!
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("ログアウトしました。")
      end

      it "ログアウトの後に操作メニューを開くと、ログイン画面に戻されること" do
        get company_users_dashboard_path
        expect(response).to redirect_to(new_user_session_path)
      end
    end

    context "システム管理者がログアウトした場合" do
      let(:admin) { create(:user) }

      before do
        sign_in admin
        delete destroy_user_session_path
      end

      it "TOP 画面に移動し、「ログアウトしました。」が表示されること" do
        expect(response).to redirect_to(root_path)
        follow_redirect!
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("ログアウトしました。")
      end

      it "ログアウトの後に企業一覧を開くと、ログイン画面に戻されること" do
        get companies_path
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end
end
