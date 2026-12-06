package golaberto

import "github.com/bonisoft3/pronto/identity"

code: meta: decisions: "decision-google-sign-in": {}

identity.#Signin & {
	signin: {
		broker:    "https://id.bonisoft3.com"
		providers: ["google"]
	}
}
