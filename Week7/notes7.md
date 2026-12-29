# Week 7 – Applicatives & Applicative Parsing

Applicatives bridge the gap between Functors and Monads, allowing functions of multiple arguments to be applied to values within a context. They are particularly useful for combining independent computations, accumulating validation errors and constructing parsers from smaller parsers.

## 1. Applicative

```haskell
import Control.Applicative
```

The type class hierarchy is `Functor` → `Applicative` → `Monad`. Each successive class provides additional capabilities.

```haskell
-- Functor
fmap  :: Functor f => (a -> b) -> f a -> f b
(<$>) :: Functor f => (a -> b) -> f a -> f b

-- Applicative
pure  :: Applicative f => a -> f a
(<*>) :: Applicative f => f (a -> b) -> f a -> f b

-- Monad
(>>=) :: Monad m => m a -> (a -> m b) -> m b
```

- `pure` places a value into a context. Equivalent to `return` for Monads.
- `<$>` (fmap) applies an ordinary function to a contextual value.
- `<*>` (app) applies a contextual function to a contextual value.
- `>>=` (bind) allows the next computation to depend on a previous result.

### Applying multi-argument functions

```haskell
(+) <$> Just 3 <*> Just 8
-- Just 11
```

Using currying, the expression groups as follows.

```haskell
((+) <$> Just 3) <*> Just 8
-- Just (3+) <*> Just 8
-- Just 11
```

Start with `<$>`, then use `<*>` for each remaining argument.

```haskell
-- Equivalent expressions
(+) <$> Just 3 <*> Just 8
pure (+) <*> Just 3 <*> Just 8
liftA2 (+) (Just 3) (Just 8)
```

`liftA2` and `liftA3` lift ordinary functions into an Applicative context.

```haskell
liftA2 :: Applicative f => (a -> b -> c) -> f a -> f b -> f c
```

**Distinction:** Applicative computations can be specified independently in advance. Monads allow previous results to determine which computation happens next.

### Additional operators

| Expression | Meaning |
|---|---|
| `f <$> u` | Apply ordinary function `f` to results of `u` |
| `x <$ u` | Replace results of `u` with `x` |
| `u <*> v` | Apply function from `u` to value from `v` |
| `u <**> v` | Apply function from `v` to value from `u`, sequencing `u` first |
| `u <* v` | Sequence both, keep left result |
| `u *> v` | Sequence both, keep right result |

```haskell
Just 3 <* Just 8    -- Just 3
Just 3 *> Just 8    -- Just 8
Just 3 <* Nothing   -- Nothing
42 <$ Just 8        -- Just 42
```

Discarding a result does **not** discard its effects.

The lecture also introduces a custom pairing operator.

```haskell
(<~>) :: Applicative f => f a -> f b -> f (a, b)
(<~>) = liftA2 (,)
```

Projecting `fst` or `snd` over the resulting pair gives the behaviour of `<*` or `*>` respectively.

## 2. Applicative instances

### Maybe

`pure = Just`. Any `Nothing` causes the combined computation to fail.

```haskell
(+) <$> Just 3 <*> Nothing    -- Nothing
```

### Lists

`pure x = [x]`. Application produces the Cartesian product of functions and arguments.

```haskell
[(+1), (*2)] <*> [3, 8]
-- [4,9,6,16]

(+) <$> [1, 2] <*> [10, 20]
-- [11,21,12,22]
```

Equivalent to `[f x | f <- fs, x <- xs]`. Result lengths multiply.

### Validated

Unlike `Either`, which returns the first error encountered, `Validated` accumulates independent errors.

```haskell
{-# LANGUAGE DeriveFunctor #-}

data Validated err a
    = Success a
    | Errors [err]
    deriving (Show, Functor)

instance Applicative (Validated err) where
    pure = Success

    Success f <*> Success x = Success (f x)
    Errors es <*> Errors fs = Errors (es ++ fs)
    Errors es <*> _         = Errors es
    _         <*> Errors es = Errors es
```

Useful when evaluating expressions containing multiple out-of-scope variables.

```haskell
(+) <$> Errors ["Unknown x"] <*> Errors ["Unknown y"]
-- Errors ["Unknown x","Unknown y"]
```

This error-accumulating Applicative cannot have a compatible Monad instance. Bind requires a successful value to determine the next computation, preventing independent error accumulation in general.

## 3. Applicative laws

```haskell
-- Identity
pure id <*> u = u

-- Homomorphism
pure f <*> pure x = pure (f x)

-- Interchange
u <*> pure x = pure ($ x) <*> u

-- Composition
u <*> (v <*> w) = pure (.) <*> u <*> v <*> w
```

The relationship between Functor and Applicative is

```haskell
f <$> u = pure f <*> u
```

Substituting this relationship and applying the Applicative laws allows the Functor composition law to be derived.

```haskell
f <$> (g <$> u) = (f . g) <$> u
```

## 4. Applicative parsing

```haskell
{-# LANGUAGE DeriveFunctor #-}

import Control.Applicative
import Data.Char
import Data.Functor
import Data.Maybe

newtype Parser a = Parser (String -> [(a, String)])
    deriving Functor
```

A parser takes input and returns a list of possible `(result, remainingInput)` pairs.

- `[]` represents failure.
- One pair represents a single successful parse.
- Multiple pairs represent multiple possible parses.

```haskell
runParser :: Parser a -> String -> [(a, String)]
runParser (Parser p) cs = p cs

parse :: Parser a -> String -> [a]
parse p cs = map fst (runParser p cs)
```

**Important:** `parse` discards leftover input. It does not require the entire input to be consumed.

### Primitive parsers

| Parser | Behaviour |
|---|---|
| `satisfy :: (Char -> Bool) -> Parser Char` | Consume one character satisfying a predicate |
| `char c` | Match exactly `c` |
| `item` | Match any single character |
| `digit` | Match a digit |
| `letter` | Match a letter |
| `noneOf cs` | Match a character outside `cs` |
| `eof :: Parser ()` | Succeed only if input is exhausted |

```haskell
digit :: Parser Char
digit = satisfy isDigit

string :: String -> Parser String
string = traverse char
```

`traverse` applies `char` to each character and sequences the resulting parsers, collecting their results.

### Applicative instance

```haskell
instance Applicative Parser where
    pure x = Parser $ \cs -> [(x, cs)]

    Parser pf <*> Parser px = Parser $ \cs ->
        [(f x, cs'') | (f, cs')  <- pf cs,
                       (x, cs'') <- px cs']
```

- `pure` always succeeds without consuming input.
- `<*>` runs the first parser, then runs the second on each remaining input.
- The function and argument are combined, returning the final leftover input.

```haskell
runParser (char '(' *> digit <* char ')') "(8)abc"
-- [('8',"abc")]
```

Both brackets must match, although their results are discarded.

## 5. Alternative

Extends Applicative with failure and choice.

```haskell
empty :: Alternative f => f a
(<|>) :: Alternative f => f a -> f a -> f a
```

```haskell
instance Alternative Parser where
    empty = Parser $ const []

    Parser p <|> Parser q = Parser $ \cs ->
        p cs ++ q cs
```

- `empty` always fails.
- `<|>` (or/alt) tries **both parsers on the same original input**, combining their results.

Unlike `<*>`, the second parser does not receive the first parser's leftover input.

The lecture's arithmetic analogy is `pure` as 1, `<*>` as multiplication, `empty` as 0 and `<|>` as addition.

### Repetition and optional parsing

```haskell
optional :: Alternative f => f a -> f (Maybe a)
many     :: Alternative f => f a -> f [a]
some     :: Alternative f => f a -> f [a]
```

- `optional p` parses zero or one occurrence.
- `many p` parses zero or more occurrences.
- `some p` parses one or more occurrences.

Their underlying definitions are

```haskell
optional p = (Just <$> p) <|> pure Nothing
many p     = some p <|> pure []
some p     = (:) <$> p <*> many p
```

This parser returns **all possible matching prefixes**.

```haskell
runParser (many digit) "38x"
-- [("38","x"),("3","8x"),("","38x")]
```

**Clarification:** Avoid `many` or `some` on parsers that can succeed without consuming input, such as `pure 3`, as repetition may never terminate.

## 6. Combining parsers

### Signed integers

```haskell
nat :: Parser Int
nat = read <$> some digit

sign :: Parser (Int -> Int)
sign = negate <$ char '-'
   <|> id     <$ char '+'
   <|> pure id

num :: Parser Int
num = sign <*> nat
```

`sign` produces a **function**, either `negate` or `id`, which `<*>` applies to the parsed natural number.

```haskell
parse num "-38"           -- [-38,-3]
parse (num <* eof) "-38"  -- [-38]
parse (num <* eof) "38x"  -- []
```

Use `<* eof` to enforce a complete parse.

### Recursive grammars

Parser combinators mirror grammar rules.

- Sequencing corresponds to `<*>`, `*>` and `<*`.
- Alternatives correspond to `<|>`.
- Repetition corresponds to `many` and `some`.
- Nested structures use recursive parsers.

In the lecture's L-system example,

```haskell
data Command = F | L | R | B [Command]
    deriving Show
```

`M`, `+` and `-` produce commands, while square brackets contain recursively parsed command sequences.

```haskell
-- Within the recursive command parser
char '[' *> ((Just . B) <$> cmds) <* char ']'
```

Unrecognised characters are consumed and mapped to `Nothing`. `catMaybes <$> many cmd` removes these ignored characters while retaining valid commands.

## Things to remember

- [ ] `<$>` takes an ordinary function, `<*>` takes a contextual function.
- [ ] Use `f <$> x <*> y <*> z` for multi-argument functions.
- [ ] `<*` keeps the left result, `*>` keeps the right.
- [ ] `<$` replaces a result while preserving effects.
- [ ] Applicative supports independent computations, Monad supports dependent ones.
- [ ] Parser `<*>` threads leftover input, `<|>` tries both on the original input.
- [ ] `many` allows zero matches, `some` requires at least one.
- [ ] Use `<* eof` when the entire input must be valid.