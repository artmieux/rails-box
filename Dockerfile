ARG ruby_image_version=latest
FROM ruby:${ruby_image_version}

WORKDIR /usr/src

# When true, the build context contains a project Gemfile (and optional
# Gemfile.lock) to install instead of the minimal rails-only Gemfile generated
# from config.json. This produces a "complete" image able to run the project's
# generators, migrations, and console.
ARG app_gemfile=false

# Resolved Rails version (after CLI overrides); empty = unpinned/latest.
ARG rails_version=

COPY . ./

RUN bundle config set --global no_document true \
    && if [ "$app_gemfile" = "true" ]; then \
         bundle install; \
       else \
         RAILS_VERSION="$rails_version" ruby make_gemfile.rb && bundle install; \
       fi

CMD ["rails", "-v"]
