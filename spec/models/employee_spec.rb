require "rails_helper"

RSpec.describe Employee, type: :model do
  describe "factory" do
    it "有効な factory を持つこと" do
      employee = build(:employee)
      expect(employee).to be_valid
    end
  end

  describe "validations" do
    describe "examinee_number" do
      it "nil の場合は invalid" do
        employee = build(:employee, examinee_number: nil)
        expect(employee).to be_invalid
        expect(employee.errors[:examinee_number]).to include("can't be blank")
      end

      it "15文字の場合は valid (境界値)" do
        employee = build(:employee, examinee_number: "A" * 15)
        expect(employee).to be_valid
      end

      it "16文字の場合は invalid (境界値超え)" do
        employee = build(:employee, examinee_number: "A" * 16)
        expect(employee).to be_invalid
        expect(employee.errors[:examinee_number]).to include("is too long (maximum is 15 characters)")
      end

      it "同じ company 内で重複する場合は invalid" do
        company = create(:company)
        create(:employee, company: company, examinee_number: "EMP9999")
        employee = build(:employee, company: company, examinee_number: "EMP9999")
        expect(employee).to be_invalid
        expect(employee.errors[:examinee_number]).to include("has already been taken")
      end

      it "違う company であれば同じ examinee_number でも valid" do
        company1 = create(:company)
        company2 = create(:company)
        create(:employee, company: company1, examinee_number: "EMP9999")
        employee = build(:employee, company: company2, examinee_number: "EMP9999")
        expect(employee).to be_valid
      end
    end

    describe "name" do
      it "nil の場合は invalid" do
        employee = build(:employee, name: nil)
        expect(employee).to be_invalid
        expect(employee.errors[:name]).to include("can't be blank")
      end

      it "50文字の場合は valid (境界値)" do
        employee = build(:employee, name: "あ" * 50)
        expect(employee).to be_valid
      end

      it "51文字の場合は invalid (境界値超え)" do
        employee = build(:employee, name: "あ" * 51)
        expect(employee).to be_invalid
        expect(employee.errors[:name]).to include("is too long (maximum is 50 characters)")
      end
    end

    describe "date_of_birth" do
      it "nil の場合は invalid" do
        employee = build(:employee, date_of_birth: nil)
        expect(employee).to be_invalid
        expect(employee.errors[:date_of_birth]).to include("can't be blank")
      end
    end

    describe "sex" do
      it "nil の場合は invalid" do
        employee = build(:employee, sex: nil)
        expect(employee).to be_invalid
        expect(employee.errors[:sex]).to include("can't be blank")
      end
    end

    describe "department" do
      it "nil の場合は valid (任意項目)" do
        employee = build(:employee, department: nil)
        expect(employee).to be_valid
      end

      it "100文字の場合は valid (境界値)" do
        employee = build(:employee, department: "あ" * 100)
        expect(employee).to be_valid
      end

      it "101文字の場合は invalid (境界値超え)" do
        employee = build(:employee, department: "あ" * 101)
        expect(employee).to be_invalid
        expect(employee.errors[:department]).to include("is too long (maximum is 100 characters)")
      end
    end

    describe "email" do
      it "nil の場合は valid (任意項目)" do
        employee = build(:employee, email: nil)
        expect(employee).to be_valid
      end

      it "空文字の場合は valid (allow_blank)" do
        employee = build(:employee, email: "")
        expect(employee).to be_valid
      end

      it "正しい形式の場合は valid" do
        employee = build(:employee, email: "test@example.com")
        expect(employee).to be_valid
      end

      it "形式が不正な場合は invalid" do
        employee = build(:employee, email: "invalid-email")
        expect(employee).to be_invalid
        expect(employee.errors[:email]).to include("is invalid")
      end

      it "255文字の場合は valid (境界値)" do
        long_email = "#{'a' * 243}@example.com"  # 243 + 12 = 255文字
        employee = build(:employee, email: long_email)
        expect(employee).to be_valid
      end

      it "255文字を超える場合は invalid" do
        long_email = "#{'a' * 244}@example.com"  # 244 + 12 = 256文字
        employee = build(:employee, email: long_email)
        expect(employee).to be_invalid
        expect(employee.errors[:email]).to include("is too long (maximum is 255 characters)")
      end
    end

    describe "password" do
      # password バリデーションは password_changed_at が present の場合のみ適用される仕様
      # （Issue #23 で変更、初期パスワード=生年月日を許容するため）。
      # そのため、バリデーションが走ることを検証するテストは password_changed_at をセットする。
      #
      # 【MVP時点の仕様範囲】
      # - モデル spec は「バリデーションの条件式が正しく機能すること」の検証に留める。
      # - 「初期パスワード=生年月日」という業務仕様の検証は、
      #   Issue #23 で作成する spec/forms/employee_csv_import_form_spec.rb で行う。
      # - 本リリース版で個別登録機能（Issue #26）が追加された際は、
      #   そのフォームオブジェクト spec に別途「手入力時の初期パス生成ロジック」の検証を追加する。

      context "password_changed_at が nil の場合（初回ログイン扱い）" do
        it "数字のみ8桁（生年月日想定）でも valid（CSV 名簿登録時の初期パスワードを許容）" do
          employee = build(:employee, password: "19800315", password_changed_at: nil)
          expect(employee).to be_valid
        end

        it "7文字（境界値未満）でも valid（バリデーションがスキップされる）" do
          employee = build(:employee, password: "abc1234", password_changed_at: nil)
          expect(employee).to be_valid
        end

        it "英字のみでも valid（バリデーションがスキップされる）" do
          employee = build(:employee, password: "onlyalphabet", password_changed_at: nil)
          expect(employee).to be_valid
        end
      end

      context "password_changed_at が present の場合（変更後の再変更）" do
        let(:changed_at) { Time.current }

        it "8文字の英数字混在の場合は valid (境界値)" do
          employee = build(:employee, password: "abcde123", password_changed_at: changed_at)
          expect(employee).to be_valid
        end

        it "7文字の場合は invalid (境界値未満)" do
          employee = build(:employee, password: "abc1234", password_changed_at: changed_at)
          expect(employee).to be_invalid
          expect(employee.errors[:password]).to include("is too short (minimum is 8 characters)")
        end

        it "英字のみの場合は invalid (数字なし)" do
          employee = build(:employee, password: "onlyalphabet", password_changed_at: changed_at)
          expect(employee).to be_invalid
          expect(employee.errors[:password]).to include("は半角英数字混在で入力してください")
        end

        it "数字のみの場合は invalid (英字なし)" do
          employee = build(:employee, password: "12345678", password_changed_at: changed_at)
          expect(employee).to be_invalid
          expect(employee.errors[:password]).to include("は半角英数字混在で入力してください")
        end

        it "記号を含む場合は invalid" do
          employee = build(:employee, password: "abcd123!", password_changed_at: changed_at)
          expect(employee).to be_invalid
          expect(employee.errors[:password]).to include("は半角英数字混在で入力してください")
        end

        it "日本語を含む場合は invalid" do
          employee = build(:employee, password: "abc123あい", password_changed_at: changed_at)
          expect(employee).to be_invalid
          expect(employee.errors[:password]).to include("は半角英数字混在で入力してください")
        end
      end

      context "新規作成の場合" do
        it "nil の場合は invalid" do
          employee = build(:employee, password: nil)
          expect(employee).to be_invalid
          expect(employee.errors[:password]).to include("can't be blank")
        end
      end

      context "登録済みの受検者で、空欄を入力した場合" do
        # create した employee には、入力したパスワードが残っている。
        # 画面からの操作と同じ状態にするため、DB から取り出し直す。
        let(:employee) { Employee.find(create(:employee).id) }

        before { employee.password = "" }

        it "context を指定しない保存では valid（空欄は「変更なし」として扱われる）" do
          expect(employee).to be_valid
        end

        it "パスワード変更画面での保存（on: :password_change）では invalid" do
          expect(employee.valid?(:password_change)).to be(false)
          expect(employee.errors[:password]).to include("can't be blank")
        end
      end

      context "確認用のパスワードが一致しない場合" do
        it "invalid" do
          employee = build(:employee, password: "abcde123", password_confirmation: "abcde124")
          expect(employee).to be_invalid
          expect(employee.errors[:password_confirmation]).to include("doesn't match Password")
        end
      end
    end

    describe "company (belongs_to)" do
      it "company が nil の場合は invalid" do
        employee = build(:employee, company: nil)
        expect(employee).to be_invalid
        expect(employee.errors[:company]).to include("must exist")
      end
    end
  end

  describe "認証（has_secure_password）" do
    let(:employee) { create(:employee, password: "abcde123") }

    it "正しいパスワードの場合は、その受検者を返すこと" do
      expect(employee.authenticate("abcde123")).to eq(employee)
    end

    it "間違ったパスワードの場合は、false を返すこと" do
      expect(employee.authenticate("abcde124")).to be(false)
    end

    it "パスワードが平文ではなく、bcrypt で変換されて保存されること" do
      digest = employee.reload.password_digest

      expect(digest).not_to include("abcde123")
      expect(BCrypt::Password.new(digest).is_password?("abcde123")).to be(true)
    end
  end

  describe "#password_change_required?" do
    it "初期パスワードのまま（password_changed_at が nil）の場合は true を返すこと" do
      employee = build(:employee, password_changed_at: nil)
      expect(employee.password_change_required?).to be(true)
    end

    it "パスワードを変更済みの場合は false を返すこと" do
      employee = build(:employee, :password_changed)
      expect(employee.password_change_required?).to be(false)
    end
  end

  describe "#responded_to?" do
    let(:employee) { create(:employee) }
    let(:period) { create(:stress_check_period, company: employee.company, name: "2026年度前期") }

    it "その実施回の回答が1件もなければ false を返すこと" do
      expect(employee.responded_to?(period)).to be(false)
    end

    it "その実施回の回答が1件でもあれば true を返すこと" do
      create(:stress_check_response, employee: employee, stress_check_period: period)

      expect(employee.responded_to?(period)).to be(true)
    end

    it "別の実施回の回答しかなければ false を返すこと" do
      other_period = create(:stress_check_period, company: employee.company, name: "2026年度後期")
      create(:stress_check_response, employee: employee, stress_check_period: other_period)

      expect(employee.responded_to?(period)).to be(false)
    end

    it "同じ会社の別の受検者の回答しかなければ false を返すこと" do
      colleague = create(:employee, company: employee.company)
      create(:stress_check_response, employee: colleague, stress_check_period: period)

      expect(employee.responded_to?(period)).to be(false)
    end

    it "別の会社の、受検者番号が同じ受検者の回答しかなければ false を返すこと" do
      other_employee = create(:employee, examinee_number: employee.examinee_number)
      other_period = create(:stress_check_period, company: other_employee.company)
      create(:stress_check_response, employee: other_employee, stress_check_period: other_period)

      expect(other_employee.company).not_to eq(employee.company)
      expect(employee.responded_to?(period)).to be(false)
    end
  end

  describe "#submit_answers!" do
    let(:employee) { create(:employee) }
    let(:period) { create(:stress_check_period, company: employee.company) }
    # 高ストレスの判定には A・B・C のスコアが必要なので、セクションを3つ作る（Issue #45）
    let(:section_a) { create(:section, code: "a") }
    let(:section_b) { create(:section, code: "b") }
    let(:section_c) { create(:section, code: "c") }
    let!(:reversed_question) { create(:question, section: section_a, reversed: true) }
    let!(:normal_question) { create(:question, section: section_a) }
    let!(:question_b) { create(:question, section: section_b) }
    let!(:question_c) { create(:question, section: section_c) }
    # A: 逆転項目に1（→4点）、それ以外に3（→3点）で、合計7点。B: 2点。C: 2点。
    # B が 77点にも 63点にも届かないので、判定は low_to_moderate_stress（高ストレスではない）になる。
    let(:answers) do
      {
        reversed_question.id.to_s => 1,
        normal_question.id.to_s => 3,
        question_b.id.to_s => 2,
        question_c.id.to_s => 2
      }
    end

    it "回答と、セクション別スコアと、高ストレスの判定結果がすべて保存されること" do
      employee.submit_answers!(stress_check_period: period, answers: answers)

      expect(StressCheckResponse.where(employee: employee, stress_check_period: period).count).to eq(4)
      expect(Judgment.find_by(employee: employee, stress_check_period: period, section: section_a).section_score).to eq(7)
      expect(Result.find_by(employee: employee, stress_check_period: period).stress_level).to eq("low_to_moderate_stress")
    end

    # 回答の保存は成功し、その後のセクション別スコアの計算で失敗する状況を作る。
    it "セクション別スコアの計算で失敗すると、先に保存した回答も取り消されること（全部か0件か）" do
      period.update!(judgment_method: :raw_score_conversion)

      expect {
        employee.submit_answers!(stress_check_period: period, answers: answers)
      }.to raise_error(Judgment::UnsupportedJudgmentMethodError)
      expect(StressCheckResponse.count).to eq(0)
      expect(Judgment.count).to eq(0)
      expect(Result.count).to eq(0)
    end

    # 回答とセクション別スコアの保存は成功し、その後の判定結果の保存で失敗する状況を作る（Issue #45）。
    # 判定結果を先に1件作っておくと、判定結果の保存が重複で失敗する。
    it "判定結果の保存で失敗すると、先に保存した回答とセクション別スコアも取り消されること（全部か0件か）" do
      create(:result, employee: employee, stress_check_period: period)

      expect {
        employee.submit_answers!(stress_check_period: period, answers: answers)
      }.to raise_error(ActiveRecord::RecordInvalid)
      expect(StressCheckResponse.count).to eq(0)
      expect(Judgment.count).to eq(0)
      expect(Result.count).to eq(1)
    end
  end
end
