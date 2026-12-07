# frozen_string_literal: true

# This script prints one of OpenVox's built-in references (configuration,
# metaparameter, indirection, report) to stdout as Markdown.

# It calls the same code as `puppet doc -r <name>`, without going through the
# `puppet doc` command, which is deprecated and due to be removed.

# Like get_typedocs.rb, it has to run in a separate process whose Ruby load path
# holds only the version of OpenVox being documented.

# Usage: ruby get_reference.rb <name> [settings, as on the puppet command line]

require 'puppet'
require 'puppet/util/reference'

name = ARGV.shift
Puppet.initialize_settings(ARGV)

reference = Puppet::Util::Reference.reference(name.to_sym)
abort("Could not find reference #{name}") unless reference

puts reference.to_markdown(true)
