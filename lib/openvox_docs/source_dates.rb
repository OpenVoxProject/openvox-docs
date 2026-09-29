# frozen_string_literal: true

require 'open3'

module OpenvoxDocs
  # When the content of each tracked file last changed, read from one
  # `git log` pass. A commit that only moved a file is not a change: the file
  # keeps the date it had under its old path. So a page moved between
  # directories, as every page was when the shared layout was introduced,
  # doesn't show up as updated on that day.
  module SourceDates
    SEPARATOR = "\x1e"

    module_function

    # { path relative to `dir` => Time } for the files under `pathspec`.
    def load(dir, pathspec)
      log, status = Open3.capture2('git', '-C', dir, 'log', '-M100%', '--relative', "--format=#{SEPARATOR}%ct",
                                   '--name-status', '-z', '--', pathspec, err: File::NULL)
      status.success? ? parse(log) : {}
    rescue SystemCallError
      {}
    end

    # Commits arrive newest first, so the first date seen for a file is its
    # last change. `names` maps a path as a commit knew it to the file's path
    # today, and grows as the walk passes the commits that moved files.
    def parse(log)
      times = {}
      names = {}
      log.split(SEPARATOR).each do |commit|
        timestamp, *fields = commit.split("\0")
        next if fields.empty?

        time = Time.at(Integer(timestamp)).utc
        fields[0] = fields[0].delete_prefix("\n")
        until fields.empty?
          status = fields.shift
          if status.start_with?('R')
            old, new = fields.shift(2)
            names[old] = names.delete(new) || new
          else
            path = fields.shift
            times[names.fetch(path, path)] ||= time
            names.delete(path) if status == 'A'
          end
        end
      end
      times
    end
  end
end
