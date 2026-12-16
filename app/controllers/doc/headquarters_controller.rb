class Doc::HeadquartersController < ApplicationController
  skip_before_action :authenticate_user!
  layout "doc"

  def index
    @headquarters = Headquarter.order(:country, :state, :city)
    fresh_when @headquarters
  end

  def show
    @headquarter = Headquarter.friendly.find(params[:id])
    @contact_directories = @headquarter.contact_directories.visibility_public.includes(contact_groups: :contacts)
    # Groups and contacts don't touch their directory (it would overwrite its updated_on date), so they're part of
    # the key themselves: a change anywhere on the page makes it stale.
    groups = ContactGroup.where(contact_directory: @contact_directories)
    fresh_when etag: [ @headquarter, @contact_directories, groups, Contact.where(contact_group: groups) ]
  end
end
