require 'support/models/book'

describe Meilisearch::Rails::SafeIndex do
  describe '#initialize' do
    let(:client) { double('client', index: double('index'), create_index: nil, fetch_index: nil) }

    before { allow(Meilisearch::Rails).to receive(:client).and_return(client) }

    it 'does not create an index that already exists' do
      described_class.new('existing', true, primary_key: :meili_id)

      expect(client).to have_received(:fetch_index).with('existing')
      expect(client).not_to have_received(:create_index)
    end

    it 'creates the index when it does not exist' do
      not_found = Meilisearch::ApiError.new(404, 'Not Found', 'code' => 'index_not_found')
      allow(client).to receive(:fetch_index).and_raise(not_found)

      described_class.new('missing', true, primary_key: :meili_id)

      expect(client).to have_received(:create_index).with('missing', { primary_key: :meili_id })
    end

    it 'raises other errors when raise_on_failure is set' do
      error = Meilisearch::ApiError.new(401, 'Unauthorized', 'code' => 'invalid_api_key')
      allow(client).to receive(:fetch_index).and_raise(error)

      expect { described_class.new('any', true, {}) }.to raise_error(Meilisearch::ApiError)
      expect(client).not_to have_received(:create_index)
    end

    it 'logs other errors when raise_on_failure is false' do
      error = Meilisearch::ApiError.new(401, 'Unauthorized', 'code' => 'invalid_api_key')
      allow(client).to receive(:fetch_index).and_raise(error)

      expect { described_class.new('any', false, {}) }.not_to raise_error
      expect(client).not_to have_received(:create_index)
    end
  end

  describe '#facet_search' do
    it 'accepts all params without error' do
      TestUtil.reset_books!

      genres = %w[Legend Fiction Crime].cycle
      authors = %w[A B C].cycle

      5.times do
        Book.create! name: Faker::Book.title, author: authors.next, genre: genres.next
      end

      expect do
        Book.index.facet_search('genre', 'Fic', filter: 'author = A')
        Book.index.facet_search('genre', filter: 'author = A')
        Book.index.facet_search('genre')
      end.not_to raise_error
    end
  end
end
