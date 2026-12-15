class CustomersController < ApplicationController
  require_role :staff
  before_action :set_customer, only: %i[show edit update destroy]

  def index
    @query = params[:q]
    @customers = Customer.search(@query).alphabetical.limit(200)
  end

  def show
    @jobs = @customer.jobs.includes(:technician).order(starts_at: :desc)
  end

  def new
    @customer = Customer.new
  end

  def create
    @customer = Customer.new(customer_params)
    if @customer.save
      if params[:book_job].present?
        redirect_to new_job_path(customer_id: @customer.id), notice: "#{@customer.name} was added. Now book the job."
      else
        redirect_to @customer, notice: "#{@customer.name} was added."
      end
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @customer.update(customer_params)
      redirect_to @customer, notice: "#{@customer.name} was updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    if @customer.destroy
      redirect_to customers_path, notice: "#{@customer.name} was deleted.", status: :see_other
    else
      redirect_to @customer, alert: "#{@customer.name} has jobs on record and can't be deleted.", status: :see_other
    end
  end

  private
    def set_customer
      @customer = Customer.find(params[:id])
    end

    def customer_params
      params.expect(customer: %i[name phone email address notes])
    end
end
