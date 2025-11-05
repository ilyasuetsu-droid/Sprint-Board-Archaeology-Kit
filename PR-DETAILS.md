## Description

This PR introduces two Clarity smart contracts that form the Sprint Board Archaeology Kit - a blockchain-based system for tracking and analyzing development stories that completed sprint cycles but never shipped to production.

## Changes

### New Contracts

#### 1. Story Point Carbon Dater (`story-point-carbon-dater.clar`)
A 310-line contract that tracks the geological age of sprint stories, particularly "quick fixes" that languish in the Done column.

**Key Features:**
- Story lifecycle management (register, start, complete, abandon)
- Automatic age calculation in blocks, days, weeks, and months
- Role-based access control with archaeologist permissions
- Metadata tracking including quick-fix identification
- Status management across different story states

**Main Functions:**
- `register-story` - Creates new story records with metadata
- `mark-completed` - Marks stories complete with age calculation
- `calculate-age` - Returns story age in multiple time units
- `start-story` - Transitions stories to in-progress state
- `abandon-story` - Marks stories as abandoned

#### 2. Acceptance Criteria Decoder Ring (`acceptance-criteria-decoder-ring.clar`)
A 375-line contract that translates ambiguous acceptance criteria (TBD) into actionable squad-level interpretations.

**Key Features:**
- Criteria definition and management system
- Squad-specific translation tracking
- Automated clarity scoring based on translation count
- Resolution history tracking
- Squad lead permissions and access control

**Main Functions:**
- `define-criteria` - Creates new acceptance criteria entries
- `add-translation` - Adds squad-specific translations with confidence levels
- `update-clarity-score` - Manual clarity score adjustment
- `resolve-criteria` - Marks criteria as fully resolved
- `register-squad-lead` - Manages squad lead permissions

## Technical Details

### Data Structures

**Story Point Carbon Dater:**
- Story records with description, points, timestamps, status, owner, sprint number
- Metadata including update tracking, quick-fix flags, geological age
- Archaeologist permissions mapping

**Acceptance Criteria Decoder Ring:**
- Criteria records with original text, timestamps, resolution status, clarity scores
- Translation mappings per squad with confidence levels
- Squad lead permissions and translation tracking
- Resolution history for audit trail

### Constants & Configuration

- Time conversion constants (blocks per day/week/month)
- Status enumeration (registered, in-progress, completed, abandoned)
- Clarity score thresholds (clear: 75+, moderate: 50+, unclear: 25+)
- Error codes for proper error handling

### Access Control

Both contracts implement:
- Contract owner privileges
- Admin role delegation
- Squad lead permissions (decoder ring)
- Archaeologist permissions (carbon dater)

## Testing

Contracts validated with `clarinet check`:
- ✓ 2 contracts checked
- All syntax validation passed
- No critical errors

## Impact

This implementation provides:
- Immutable record of sprint story lifecycle
- Transparent age tracking for technical debt
- Cross-squad collaboration on acceptance criteria
- Data-driven insights into story completion patterns
- Foundation for sprint retrospective analytics

## Code Quality

- Clean Clarity syntax throughout
- Comprehensive error handling
- Read-only functions for data access
- Private helper functions for code reuse
- Extensive inline documentation

## Files Changed

- `contracts/story-point-carbon-dater.clar` (310 lines) - New
- `contracts/acceptance-criteria-decoder-ring.clar` (375 lines) - New
- `Clarinet.toml` - Updated with contract definitions
- Test files generated for both contracts

## Next Steps

- [ ] Implement comprehensive unit tests
- [ ] Deploy to devnet for integration testing
- [ ] Add frontend integration examples
- [ ] Document API usage patterns
- [ ] Create migration guides for existing sprint boards
