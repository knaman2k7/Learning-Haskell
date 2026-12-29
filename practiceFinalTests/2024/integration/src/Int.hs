module Int where

import GHC.Real
import Data.List
import Data.Maybe

import Types
import Utilities
import Examples

--
-- Universal assumptions/preconditions:
-- 1. All polynomials are in standard form with decreasing
--    powers of x
-- 2. 0 is represented by P [(0, 0)]; [] is not a valid polynomial.
-- 3. All constants will be polynomials of the form [(c, 0)]
-- 4. All divisors in Pow will be non-zero
--

--------------------------------------------------------------------------
-- Part I

combine :: Polynomial -> Polynomial
combine pol = map step exps
    where
        exps = reverse $ sort $ nub $ map snd pol
        step exp = 
            ( sum $ map fst (filter (\(_,expi) -> expi == exp) pol), exp)
            

addP :: Polynomial -> Polynomial -> Polynomial
addP p1 p2 = combine $ p1 ++ p2
            

mulP :: Polynomial -> Polynomial -> Polynomial
mulP p1 p2 = combine [ (cof1*cof2, exp1+exp2) | (cof1,exp1) <- p1, (cof2,exp2) <- p2 ]


sumP :: [Polynomial] -> Polynomial
sumP = foldl addP []

prodP :: [Polynomial] -> Polynomial
prodP = foldl mulP [(1,0)]

diffT :: Term -> Term
diffT (_,0) = (0,0)
diffT (cof,exp) = (cof*fromIntegral exp,exp-1)

intT :: Term -> Term
intT (cof,exp) = (cof / fromIntegral (exp+1), exp+1)

diffP :: Polynomial -> Polynomial
diffP = map diffT

intP :: Polynomial -> Polynomial
intP = map intT

--------------------------------------------------------------------------
-- Part II

toExpr :: Rational -> Expr
toExpr n = P [(n, 0)]

isConstant :: Expr -> Bool
isConstant (P [(_, 0)]) = True
isConstant _ = False

diffE :: Expr -> Expr
diffE (P pol) = P (diffP pol)
diffE (Add exp1 exp2) = (Add (diffE exp1) (diffE exp2))
diffE (Mul exp1 exp2) = Add ( Mul exp1 (diffE exp2) ) ( Mul (diffE exp1) exp2 )
diffE (Pow exp n) = 
    Mul 
        (Mul (toExpr n) (diffE exp))
        (Pow exp (n-1))
diffE (Log exp) = Mul (diffE exp) (Pow exp (-1))


--------------------------------------------------------------------------
-- Part III

intE :: Expr -> Maybe Expr
intE = undefined

applyICR :: Expr -> Expr -> Maybe Expr
applyICR = undefined

--------------------------------------------------------------------------
-- Test helpers

simplifiedDiff :: Expr -> Expr
simplifiedDiff = simplify . diffE

printDiff :: Expr -> IO ()
printDiff = prettyPrint . simplifiedDiff

simplifiedInt :: Expr -> Maybe Expr
simplifiedInt = fmap simplify . intE

printInt :: Expr -> IO ()
printInt e = maybe (putStrLn "Fail") prettyPrint (simplifiedInt e)
