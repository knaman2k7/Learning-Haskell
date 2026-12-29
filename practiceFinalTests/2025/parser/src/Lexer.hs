module Lexer where

import Data.Char

import Types

tokenTable :: [(Char, Token)]
tokenTable = [ ('=', Eq)
             , ('+', Plus)
             , ('-', Minus)
             , ('*', Times)
             , ('(', LParen)
             , (')', RParen)
             , ('{', LBrace)
             , ('}', RBrace)
             , (';', Semi)
             ]

tokenise :: String -> Either Error [Token]
tokenise [] = Right []
tokenise s@(c : cs)
  | isSpace c = tokenise cs
  | isDigit c = let (ds, rest) = span isDigit s
                in (Nat (read ds) :) <$> tokenise rest
  | isAsciiLetter c = let (v, rest) = span isIdentChar s
                      in (keywordOrIdent v :) <$> tokenise rest
  | otherwise = case lookup c tokenTable of
      Just t  -> (t :) <$> tokenise cs
      Nothing -> Left (BadChar c)
  where
    isAsciiLetter x = isAsciiLower x || isAsciiUpper x
    isIdentChar x = isAsciiLetter x || isDigit x
    keywordOrIdent "while" = WhileTok
    keywordOrIdent v = Ident v
