# ArtForge - Decentralized Digital Art Gallery Platform

## Overview

ArtForge is a blockchain-based art collection and gallery management system built on the Stacks blockchain using Clarity smart contracts. It provides a decentralized platform for curators to create galleries, exhibit digital artworks, and manage collaborative access with granular role-based permissions.

## Features

- **Gallery Creation**: Curators can establish dedicated art galleries with custom titles
- **Artwork Management**: Exhibit, view, update, and remove digital artworks with cryptographic verification
- **Role-Based Access Control**: Three-tier permission system for managing collaborator access
- **Gallery Status Control**: Ability to open or close galleries to control access
- **Ownership Transfer**: Transfer gallery curation rights to other principals
- **Visitor Tracking**: Automatic tracking of gallery visits and artwork views
- **Emergency Controls**: Platform-wide freeze mechanism for administrators

## Architecture

### Data Structures

#### Art Galleries
- **gallery-id**: Unique identifier for each gallery
- **curator**: Lead curator (principal address)
- **title**: Gallery name (up to 64 ASCII characters)
- **opened-at**: Block height when gallery was created
- **is-closed**: Boolean flag indicating gallery status
- **visitor-count**: Number of gallery interactions

#### Gallery Artworks
- **piece-hash**: Cryptographic hash of the artwork (32-byte buffer)
- **description**: Artwork description (up to 256 ASCII characters)
- **minted-at**: Block height when artwork was added
- **last-viewed**: Block height of last access
- **rarity-tier**: Rarity classification (0-3)

#### Curator Rights
- **role-level**: Permission level granted to collaborator
- **appointed-at**: Block height when access was granted
- **appointed-by**: Principal who granted the access

### Role Levels

1. **ROLE_VIEWER (u1)**: Read-only access to view artworks
2. **ROLE_CONTRIBUTOR (u2)**: Ability to exhibit and update artworks
3. **ROLE_CURATOR (u3)**: Full management including removal and status control

## Public Functions

### Gallery Management

#### open-gallery
```clarity
(open-gallery (title (string-ascii 64)))
```
Creates a new art gallery with the specified title. Returns the gallery ID.

**Requirements:**
- Platform must not be frozen
- Title must not be empty

#### toggle-gallery-status
```clarity
(toggle-gallery-status (gallery-id uint) (closed bool))
```
Opens or closes a gallery. Closed galleries cannot be modified or viewed.

**Requirements:**
- Caller must have ROLE_CURATOR level access
- Platform must not be frozen

#### handover-curation
```clarity
(handover-curation (gallery-id uint) (new-curator principal))
```
Transfers lead curator responsibility to another principal.

**Requirements:**
- Caller must be the current lead curator
- New curator must be different from current curator
- Platform must not be frozen

### Artwork Management

#### exhibit-artwork
```clarity
(exhibit-artwork (gallery-id uint) (artwork-id (string-ascii 32)) (piece-hash (buff 32)) (description (string-ascii 256)) (rarity-tier uint))
```
Adds a new artwork to the specified gallery.

**Requirements:**
- Caller must have ROLE_CONTRIBUTOR level access
- Gallery must not be closed
- Artwork ID must be unique within the gallery
- All input fields must be valid
- Rarity tier must be between 0-3
- Platform must not be frozen

#### view-artwork
```clarity
(view-artwork (gallery-id uint) (artwork-id (string-ascii 32)))
```
Retrieves artwork details and updates the last-viewed timestamp.

**Requirements:**
- Caller must have ROLE_VIEWER level access
- Gallery must not be closed
- Artwork must exist
- Platform must not be frozen

#### revise-description
```clarity
(revise-description (gallery-id uint) (artwork-id (string-ascii 32)) (new-description (string-ascii 256)))
```
Updates the description of an existing artwork.

**Requirements:**
- Caller must have ROLE_CONTRIBUTOR level access
- Gallery must not be closed
- Artwork must exist
- New description must not be empty
- Platform must not be frozen

#### remove-artwork
```clarity
(remove-artwork (gallery-id uint) (artwork-id (string-ascii 32)))
```
Permanently removes an artwork from the gallery.

**Requirements:**
- Caller must have ROLE_CURATOR level access
- Gallery must not be closed
- Artwork must exist
- Platform must not be frozen

### Access Control

#### appoint-collaborator
```clarity
(appoint-collaborator (gallery-id uint) (collaborator principal) (role-level uint))
```
Grants access to a collaborator with specified role level.

**Requirements:**
- Caller must be the lead curator
- Role level must be valid (1-3)
- Collaborator must be different from caller
- Platform must not be frozen

#### dismiss-collaborator
```clarity
(dismiss-collaborator (gallery-id uint) (collaborator principal))
```
Revokes a collaborator's access to the gallery.

**Requirements:**
- Caller must be the lead curator
- Collaborator must be different from caller
- Platform must not be frozen

### Platform Administration

#### freeze-platform
```clarity
(freeze-platform (frozen bool))
```
Enables or disables platform-wide freeze. Only callable by platform curator.

**Requirements:**
- Caller must be the platform curator

## Read-Only Functions

- **get-gallery-details**: Retrieve complete gallery information
- **get-collaborator-role**: Check collaborator's role level
- **get-collaborator-galleries**: List all galleries accessible to a collaborator
- **artwork-exists**: Check if an artwork exists in a gallery
- **get-next-gallery-id**: Get the next available gallery ID
- **is-platform-frozen**: Check platform freeze status

## Error Codes

- **ERR_FORBIDDEN (u100)**: Unauthorized operation or platform frozen
- **ERR_ARTWORK_MISSING (u101)**: Specified artwork does not exist
- **ERR_ARTWORK_DUPLICATE (u102)**: Artwork already exists in gallery
- **ERR_BAD_REQUEST (u103)**: Invalid input parameters
- **ERR_GALLERY_MISSING (u104)**: Gallery does not exist
- **ERR_NO_RIGHTS (u105)**: Insufficient role level
- **ERR_GALLERY_CLOSED (u106)**: Gallery is closed and cannot be accessed
- **ERR_AUTHENTICATION_FAILED (u107)**: Authentication verification failed

## Security Considerations

1. **Role-Based Access Control**: Three-tier system ensures appropriate permission segregation
2. **Input Validation**: All user inputs are validated before processing
3. **Gallery Status Control**: Closed galleries prevent unauthorized modifications
4. **Lead Curator Authority**: Only lead curators can manage collaborator access
5. **Platform Freeze**: Emergency mechanism to halt all platform operations
6. **Audit Trail**: All artwork views and gallery visits are tracked on-chain

## Usage Examples

### Creating a Gallery
```clarity
(contract-call? .artforge open-gallery "Modern Art Collection")
```

### Exhibiting Artwork
```clarity
(contract-call? .artforge exhibit-artwork u1 "ART001" 0x1234... "Abstract landscape piece" u2)
```

### Appointing a Collaborator
```clarity
(contract-call? .artforge appoint-collaborator u1 'ST1ARTIST ROLE_CONTRIBUTOR)
```

### Viewing an Artwork
```clarity
(contract-call? .artforge view-artwork u1 "ART001")
```

## Limitations

- Maximum 100 galleries per collaborator
- Artwork IDs limited to 32 ASCII characters
- Descriptions limited to 256 ASCII characters
- Gallery titles limited to 64 ASCII characters
- Rarity tiers range from 0-3
- Closed galleries cannot be accessed or modified

## Validation Rules

All public functions implement comprehensive input validation:
- **Artwork IDs**: Must be non-empty strings
- **Piece Hashes**: Must be non-empty 32-byte buffers
- **Descriptions**: Must be non-empty strings
- **Collaborators**: Must be different from the transaction sender
- **Role Levels**: Must be within valid range (1-3)
- **Rarity Tiers**: Must be within valid range (0-3)

## Deployment

Deploy the contract to the Stacks blockchain using Clarinet or the Stacks blockchain interface. The deploying address will become the platform curator with emergency freeze privileges.

## Development Setup

1. Install Clarinet for local development and testing
2. Clone the repository containing the contract
3. Run `clarinet check` to verify contract syntax
4. Use `clarinet test` to run test suite
5. Deploy to testnet for integration testing

## Testing Considerations

Ensure comprehensive testing of:
- Gallery creation and management workflows
- Artwork CRUD operations with various role levels
- Access control enforcement at all permission tiers
- Gallery status changes and their effects
- Curator transfer operations
- Platform freeze activation and deactivation
- Input validation for all edge cases
- Visitor count tracking accuracy