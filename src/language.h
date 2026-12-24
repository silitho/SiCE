// SiCE – tools: language of the answers of "explain", "why" and "hint" (FR-182, SPEC EXT-99).
#pragma once

namespace sice {

enum class Language { English, German };

// The UCI option "Language".
Language answerLanguage();

}  // namespace sice
