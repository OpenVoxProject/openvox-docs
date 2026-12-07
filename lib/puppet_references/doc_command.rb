# frozen_string_literal: true

require 'puppet_references'
require 'puppet_references/puppet_command'
module PuppetReferences
  # Gets one of the references that `puppet doc -r <name>` used to print. That
  # command is deprecated upstream, so this runs a script that calls the
  # reference code directly.
  class DocCommand < PuppetReferences::PuppetCommand
    REFERENCE_SCRIPT = PuppetReferences::BASE_DIR + 'lib/puppet_references/quarantine/get_reference.rb'

    attr_reader :name

    def initialize(name, puppet_dir = PuppetReferences::PUPPET_DIR)
      @name = name
      super("ruby #{REFERENCE_SCRIPT} #{name} #{PUPPET_OPTIONS}", puppet_dir)
    end
  end
end
