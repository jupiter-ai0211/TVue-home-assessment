class UsersController < ApplicationController
  require_role :owner
  before_action :set_user, only: %i[edit update destroy]

  def index
    @users = User.alphabetical.group_by(&:role)
  end

  def new
    @user = User.new(role: "technician")
  end

  def create
    @user = User.new(user_params)
    if @user.save
      redirect_to users_path, notice: "#{@user.name} was added."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    attributes = user_params
    attributes = attributes.except(:password) if attributes[:password].blank?

    if changing_own_role?(attributes)
      @user.errors.add(:role, "can't be changed on your own account")
      render :edit, status: :unprocessable_entity
    elsif @user.update(attributes)
      redirect_to users_path, notice: "#{@user.name} was updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    if @user == current_user
      redirect_to edit_user_path(@user), alert: "You can't delete your own account.", status: :see_other
    elsif @user.discard
      redirect_to users_path, notice: "#{@user.name} was deleted.", status: :see_other
    else
      redirect_to edit_user_path(@user), alert: @user.errors.full_messages.to_sentence, status: :see_other
    end
  end

  private
    def set_user
      @user = User.find(params[:id])
    end

    def user_params
      params.expect(user: %i[name email_address phone role password])
    end

    def changing_own_role?(attributes)
      @user == current_user && attributes[:role].present? && attributes[:role] != @user.role
    end
end
