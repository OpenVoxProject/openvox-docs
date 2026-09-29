# frozen_string_literal: true

require_relative '../../lib/openvox_docs/source_dates'

RSpec.describe OpenvoxDocs::SourceDates do
  # One `git log --name-status -z` record per commit, newest first.
  def log(*commits)
    commits.map { |time, *fields| "\x1e#{time}\0\n#{fields.join("\0")}\0" }.join
  end

  it 'dates a file by the newest commit that changed it' do
    dates = described_class.parse(log([300, 'M', 'a.md'], [200, 'M', 'a.md', 'A', 'b.md'], [100, 'A', 'a.md']))

    expect(dates).to eq('a.md' => Time.at(300).utc, 'b.md' => Time.at(200).utc)
  end

  it 'keeps the date a file had before it was moved' do
    dates = described_class.parse(log([300, 'R100', 'old/a.md', 'new/a.md'], [200, 'M', 'old/a.md'], [100, 'A', 'old/a.md']))

    expect(dates).to eq('new/a.md' => Time.at(200).utc)
  end

  it 'follows a file through several moves' do
    dates = described_class.parse(log([400, 'R100', 'b.md', 'c.md'], [300, 'R100', 'a.md', 'b.md'], [200, 'M', 'a.md']))

    expect(dates).to eq('c.md' => Time.at(200).utc)
  end

  it 'does not give a file the history of an earlier file at the same path' do
    dates = described_class.parse(log([300, 'A', 'a.md'], [200, 'D', 'a.md'], [100, 'A', 'a.md']))

    expect(dates).to eq('a.md' => Time.at(300).utc)
  end

  it 'skips commits that list no files, such as merges' do
    expect(described_class.parse("\x1e300\0\x1e200\0\nM\0a.md\0")).to eq('a.md' => Time.at(200).utc)
  end
end
