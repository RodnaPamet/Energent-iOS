import Foundation

/// A page of a list. The server sends the collection under `rows` or under
/// `items`, depending on the route; a body with neither is an error, never an
/// empty list, because an empty list is a claim that nothing exists.
public struct PagedResponse<Item: Decodable & Sendable>: Decodable, Sendable {
    public let items: [Item]

    /// The server stopped at its limit: there is more than what is here.
    public let truncated: Bool
    public let pageInfo: PageInfo?
    public let nextCursor: String?

    /// Which key held the collection, for diagnosis.
    package let collectionKey: String

    public struct PageInfo: Decodable, Sendable {
        public let hasNextPage: Bool?
        public let endCursor: String?
        public let totalCount: Int?
    }

    private enum CodingKeys: String, CodingKey {
        case rows, items, truncated, pageInfo, nextCursor
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let rows = try container.decodeIfPresent([Item].self, forKey: .rows)
        let items = try container.decodeIfPresent([Item].self, forKey: .items)

        switch (rows, items) {
        case (let rows?, nil):
            self.items = rows
            collectionKey = "rows"
        case (nil, let items?):
            self.items = items
            collectionKey = "items"
        case (let rows?, _?):
            // No known route sends both. Take one and record it.
            self.items = rows
            collectionKey = "rows+items"
        case (nil, nil):
            throw DecodingError.keyNotFound(CodingKeys.items, .init(
                codingPath: decoder.codingPath,
                debugDescription: "Neither `rows` nor `items` is present"
            ))
        }

        truncated = try container.decodeIfPresent(Bool.self, forKey: .truncated) ?? false
        pageInfo = try container.decodeIfPresent(PageInfo.self, forKey: .pageInfo)
        nextCursor = try container.decodeIfPresent(String.self, forKey: .nextCursor)
    }
}
