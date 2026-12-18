require 'spec_helper'

describe Devise::DeviseXfactorAuthenticationController, type: :controller do
  describe 'is_fully_authenticated? helper' do
    def post_code(code)
      if Rails::VERSION::MAJOR >= 5
        post :update, params: { code: code }
      else
        post :update, code: code
      end
    end

    before do
      sign_in
    end

    context 'after user enters valid OTP code' do
      it 'returns true' do
        controller.current_user.send_new_otp
        post_code controller.current_user.direct_otp
        expect(subject.is_fully_authenticated?).to eq true
      end
    end

    context 'when user has not entered any OTP yet' do
      it 'returns false' do
        get :show

        expect(subject.is_fully_authenticated?).to eq false
      end
    end

    context 'when user enters an invalid OTP' do
      it 'returns false' do
        post_code '12345'

        expect(subject.is_fully_authenticated?).to eq false
      end
    end
  end

  describe 'PUT update' do
    render_views

    before do
      sign_in
    end

    it 'shows the failed attempt message on the code page' do
      controller.current_user.send_new_otp
      put :update, params: { code: 'wrong' }

      expect(response.body).to include('<p>Attempt failed.</p>')
    end

    context 'when remembering the browser' do
      around do |example|
        original = User.remember_otp_session_for_seconds
        User.remember_otp_session_for_seconds = 30.days
        example.run
        User.remember_otp_session_for_seconds = original
      end

      it 'sets the remember cookie as HttpOnly' do
        controller.current_user.send_new_otp
        put :update, params: { code: controller.current_user.direct_otp }

        cookie = Array(response.headers['Set-Cookie']).join("\n").split("\n").
          find { |c| c.start_with?(DeviseXfactorAuthentication::REMEMBER_TFA_COOKIE_NAME) }
        expect(cookie).to match(/httponly/i)
      end
    end
  end
end
