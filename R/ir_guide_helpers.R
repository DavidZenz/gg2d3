gg2d3_ir_guide_key <- function(key) {
  paste(as.character(serialize(list(value = as.character(key$value),
                                   label = as.character(key$label)), NULL, version = 2)),
        collapse = "")
}

gg2d3_ir_merge_guides <- function(guides) {
  merged <- list()
  for (guide in guides) {
    keys <- vapply(guide$keys, gg2d3_ir_guide_key, character(1))
    match_index <- which(vapply(merged, function(other) {
      identical(guide$type, "legend") && isTRUE(guide$discrete) &&
        identical(other$type, "legend") && isTRUE(other$discrete) &&
        identical(guide$title, other$title) && length(guide$source_variables) > 0L &&
        identical(guide$source_variables, other$source_variables) &&
        length(keys) == length(other$keys) &&
        setequal(keys, vapply(other$keys, gg2d3_ir_guide_key, character(1)))
    }, logical(1)))
    if (!length(match_index)) {
      merged[[length(merged) + 1L]] <- guide
      next
    }
    index <- match_index[1]
    target <- merged[[index]]
    target_keys <- vapply(target$keys, gg2d3_ir_guide_key, character(1))
    for (j in seq_along(target$keys)) {
      source_key <- guide$keys[[match(target_keys[j], keys)]]
      additions <- setdiff(names(source_key), names(target$keys[[j]]))
      target$keys[[j]][additions] <- source_key[additions]
    }
    target$aesthetics <- unique(c(target$aesthetics, guide$aesthetics))
    merged[[index]] <- target
  }
  merged
}
