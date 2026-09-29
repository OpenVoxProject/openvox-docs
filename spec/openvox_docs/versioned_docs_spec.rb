# frozen_string_literal: true

require 'tmpdir'
require_relative '../../lib/openvox_docs/versioned_docs'

RSpec.describe OpenvoxDocs::VersionedDocs do
  def products
    described_class.fill_defaults(
      'openvox' => { 'latest' => '9x', 'versions' => [{ 'id' => '9x' }, { 'id' => '8x' }] },
      'openbolt' => {
        'latest' => 'latest', 'single_version' => true,
        'versions' => [{ 'id' => 'latest', 'label' => '9.x', 'collection' => '_openbolt_latest',
                         'base' => '/openbolt/latest/',
                         'aliases' => [{ 'collection' => '_openbolt_5x', 'base' => '/openbolt/5.x/' }], }],
      },
    )
  end

  def write(dir, files)
    files.each do |rel, content|
      path = File.join(dir, rel)
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, content)
    end
  end

  let(:docs) { Dir.mktmpdir }

  after do
    FileUtils.chmod_R('u+w', docs)
    FileUtils.rm_rf(docs)
  end

  it "derives a version's label, collection, and base from its id" do
    expect(products['openvox']['versions'].first).to include('label' => '9.x', 'collection' => '_openvox_9x', 'base' => '/openvox/9.x/')
  end

  it "reads the major from the label when the id isn't numbered" do
    expect(products.values.flat_map { |product| product['versions'] }.map { |version| described_class.major(version) }).to eq([9, 8, 9])
  end

  describe '.register' do
    let(:config) { {}.tap { |config| described_class.register(config, products) } }
    let(:permalinks) do
      {
        'openvox_latest' => '/openvox/latest/:path:output_ext',
        'openvox_8x' => '/openvox/8.x/:path:output_ext',
        'openvox_9x' => '/openvox/9.x/:path:output_ext',
        'openbolt_latest' => '/openbolt/latest/:path:output_ext',
        'openbolt_5x' => '/openbolt/5.x/:path:output_ext',
      }
    end

    it 'registers each version, the latest alias, and listed aliases' do
      expect(config['collections'].transform_values { |c| c['permalink'] }).to eq(permalinks)
    end

    it "gives the latest alias and listed aliases their version's sidebar" do
      navs = config['defaults'].to_h { |d| [d['scope']['type'], d['values']['nav']] }

      expect(navs).to include('openvox_latest' => 'openvox_9x', 'openbolt_5x' => 'openbolt_latest')
    end
  end

  describe '.assemble' do
    before do
      write(docs, '_openvox/index.md' => "shared\n", '_openvox/notes.md' => "nine\n",
                  '_openvox/new.md' => "---\nsince: 9\n---\n",
                  '_openvox_versions/8x/notes.md' => "eight\n", '_openvox_versions/8x/gone.md' => "only eight\n",
                  '_openbolt/index.md' => "bolt\n")
      described_class.assemble(docs, products)
    end

    def pages(collection)
      Dir.glob('*.md', base: File.join(docs, collection)).sort.to_h { |f| [f, File.read(File.join(docs, collection, f))] }
    end

    it 'gives the newest version the shared pages' do
      expect(pages('_openvox_9x')).to eq('index.md' => "shared\n", 'notes.md' => "nine\n", 'new.md' => "---\nsince: 9\n---\n")
    end

    it 'gives an older version its own pages over the shared ones, without pages newer than it' do
      expect(pages('_openvox_8x')).to eq('index.md' => "shared\n", 'notes.md' => "eight\n", 'gone.md' => "only eight\n")
    end

    it 'links the latest alias and listed aliases to their version' do
      links = Dir.children(docs).select { |name| File.symlink?(File.join(docs, name)) }

      expect(links.sort.to_h { |name| [name, File.readlink(File.join(docs, name))] })
        .to eq('_openbolt_5x' => '_openbolt_latest', '_openvox_latest' => '_openvox_9x')
    end

    it "removes a page whose source is gone and leaves files it didn't write" do
      File.write(File.join(docs, '_openvox_9x', 'generated.md'), "reference\n")
      FileUtils.rm(File.join(docs, '_openvox', 'notes.md'))
      described_class.assemble(docs, products)

      expect(pages('_openvox_9x').keys).to eq(%w[generated.md index.md new.md])
    end
  end

  describe '.nav_map' do
    let(:nav_map) do
      [
        { 'nav_key' => 'openvox_9x', 'collections' => 'openvox_9x|openvox_latest', 'base' => '/openvox/latest/' },
        { 'nav_key' => 'openvox_8x', 'collections' => 'openvox_8x', 'base' => '/openvox/8.x/' },
        { 'nav_key' => 'openbolt_latest', 'collections' => 'openbolt_latest|openbolt_5x', 'base' => '/openbolt/latest/' },
      ]
    end

    it 'lists the collections that show each sidebar' do
      expect(described_class.nav_map(products)).to eq(nav_map)
    end
  end

  describe '.build_navs' do
    let(:navs) do
      { 'openvox' => [
        { 'text' => 'OpenVox {major}', 'items' => [
          { 'text' => 'From 8 to 9', 'text_8x' => 'From 7 to 8', 'link' => 'index.html' },
          { 'text' => 'New', 'link' => 'new.html' },
          { 'text' => 'Gone', 'link' => 'gone.html#section' },
          { 'text' => 'Generated', 'link' => 'configuration.html' },
        ], },
      ] }
    end

    def links(nav)
      nav.flat_map { |group| [group['text'], *group['items'].map { |item| "#{item['text']} -> #{item['link']}" }] }
    end

    before do
      write(docs, '_openvox/index.md' => '', '_openvox/new.md' => "---\nsince: 9\n---\n", '_openvox_versions/8x/gone.md' => '')
      described_class.build_navs(navs, docs, 'openvox', products['openvox'])
    end

    it 'fills in the major and keeps links to pages no version has in its sources' do
      expect(links(navs['openvox_9x']))
        .to eq(['OpenVox 9', 'From 8 to 9 -> index.html', 'New -> new.html', 'Generated -> configuration.html'])
    end

    it "applies a version's own text and drops links to pages it lacks" do
      expect(links(navs['openvox_8x']))
        .to eq(['OpenVox 8', 'From 7 to 8 -> index.html', 'Gone -> gone.html#section', 'Generated -> configuration.html'])
    end

    it 'leaves the per-version text out of the built sidebar' do
      expect(navs['openvox_8x'].first['items'].flat_map(&:keys).uniq).to eq(%w[text link])
    end
  end
end
