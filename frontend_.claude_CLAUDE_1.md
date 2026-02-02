# Image Data Platform Frontend - Project Context

## Development Principles

### User Workspace Protection

**CRITICAL RULE: User Consent Required for UI Changes**

- **NEVER change any user-facing UI, layout, or usage patterns without explicit user approval**
- All design changes MUST be compatible with existing user workflows
- When multiple solutions exist, research and present options for user to choose
- Preserve user's established interaction patterns and spatial memory

**Examples:**
- ✅ **Correct**: User asks to restore old search UI → Research both old and new patterns → Present options → Implement user's choice
- ❌ **Wrong**: Assume a "better" UI design and implement without asking → User's workflow is disrupted

**Rationale:**
Users develop muscle memory and spatial awareness of their tools. Changing UI without consent:
- Disrupts productivity and workflow
- Breaks established mental models
- Causes frustration and confusion
- Violates user autonomy

### Compatibility First

When implementing features or fixes:
1. **Preserve existing functionality** - New features should not break current usage
2. **Backward compatibility** - Maintain support for established patterns
3. **Research alternatives** - When better solutions exist, present options rather than forcing changes
4. **User choice** - Let users decide between old/new approaches when both are valid

## Project Structure

This is a React 18 + TypeScript + Vite frontend application for medical image data management.

### Key Components
- **StudySearch**: Medical examination search and management
- **Projects**: Project-based organization of studies
- **Column Manager**: User-customizable table columns
- **Batch Actions**: Extensible action system for bulk operations

### Technology Stack
- React 18 with TypeScript
- Ant Design v5 for UI components
- React Router for navigation
- Custom hooks for state management
- Playwright for E2E testing

## Code Quality Standards

- Follow existing code patterns and conventions
- Use TypeScript strict mode
- Maintain accessibility standards
- Write self-documenting code with clear variable/function names
- Test critical user workflows before committing
