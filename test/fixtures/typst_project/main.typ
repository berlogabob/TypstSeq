#import "template.typ": thesis

#show: thesis.with(title: "Fixture thesis")

#include "chapters/01-intro.typ"
#include "chapters/02-method.typ"

#bibliography("references.bib", title: "References", style: "apa")
