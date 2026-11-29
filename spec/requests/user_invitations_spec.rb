require "rails_helper"

RSpec.describe "UserInvitations", type: :request do
  # 企業登録（システム管理者）のときと同じように、企業担当者を招待する
  let(:company) { create(:company) }
  let!(:invited_user) do
    User.invite!(email: "invited@example.com", name: "招待 太郎", role: :company_hr, company: company)
  end
  let(:token) { invited_user.raw_invitation_token }

  describe "GET /users/invitation/accept（Issue #55）" do
    it "招待メールのリンクを開くと、パスワードの設定画面が表示されること" do
      get accept_user_invitation_path(invitation_token: token)
      expect(response).to have_http_status(:ok)
    end

    context "招待のトークンが不正な場合" do
      before { get accept_user_invitation_path(invitation_token: "invalid_token") }

      it "TOP 画面に移動し、「招待コードが不正です。」が表示されること" do
        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to eq("招待コードが不正です。")
      end
    end
  end

  describe "PUT /users/invitation（Issue #55）" do
    context "規則に合うパスワードを設定した場合" do
      before do
        put user_invitation_path, params: {
          user: { invitation_token: token, password: "newpass123", password_confirmation: "newpass123" }
        }
      end

      it "操作メニューに移動し、「パスワードを設定し、ログインしました。」が表示されること" do
        expect(response).to redirect_to(company_users_dashboard_path)
        expect(flash[:notice]).to eq("パスワードを設定し、ログインしました。")
      end

      it "招待が承諾済みになること" do
        expect(invited_user.reload.invitation_accepted_at).to be_present
      end
    end

    context "規則に合わないパスワード（英字だけ）を設定した場合" do
      before do
        put user_invitation_path, params: {
          user: { invitation_token: token, password: "abcdefgh", password_confirmation: "abcdefgh" }
        }
      end

      it "招待が承諾されず、招待中のままであること" do
        expect(invited_user.reload.invitation_accepted_at).to be_nil
      end

      it "ログインしていない状態のままであること" do
        get company_users_dashboard_path
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end
end
