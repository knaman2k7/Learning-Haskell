import Control.Applicative
import Control.Applicative

-- Exemplar 1
finalGrade :: Maybe Double -> Maybe Double -> Maybe Double -> Maybe Double
finalGrade x y z = 
    calculate <$> x <*> y <*> z
    where
        calculate a b c = 0.2*a + 0.3*b + 0.5*c


-- Exemplar 2
meals :: [String] -> [String] -> [String] -> [(String, String, String)]
meals mains sides drinks = 
    (,,) <$> mains <*> sides <*> drinks


-- Question 1
totalCost :: Maybe Double -> Maybe Int -> Maybe Double -> Maybe Double
totalCost price quantity delivery = 
    (\p q d -> p*(fromIntegral q) + d) <$> price <*> quantity <*> delivery


-- Question 2
calculations :: [Int -> Int -> Int] -> [Int] -> [Int] -> [Int]
calculations operations xs ys = operations <*> xs <*> ys



-- Question 3
data User = User String Int
    deriving Show

checkName :: String -> Maybe String
checkName name
    | null name = Nothing
    | otherwise = Just name

checkAge :: Int -> Maybe Int
checkAge age
    | age < 18  = Nothing
    | otherwise = Just age

checkPassword :: String -> Maybe ()
checkPassword password
    | length password < 8 = Nothing
    | otherwise           = Just ()

checkTerms :: Bool -> Maybe ()
checkTerms accepted
    | accepted  = Just ()
    | otherwise = Nothing

-- a)
register :: String -> Int -> String -> Bool -> Maybe User
register name age password tc = 
    User <$> checkName name
         <*> checkAge age
         <* checkPassword password
         <* checkTerms tc 

-- b)
registrationMessage :: String -> Int -> String -> Bool -> Maybe String
registrationMessage name age ps tc = 
    "Registration Successful" <$ register name age ps tc



-- Question 4

-- a)
pairA :: Applicative f => f a -> f b -> f (a, b)
pairA p1 p2 = (,) <$> p1 <*> p2


-- b)
keepLeft :: Applicative f => f a -> f b -> f a
keepLeft p1 p2 = fst <$> pairA p1 p2


-- c)
keepRight :: Applicative f => f a -> f b -> f b
keepRight p1 p2 = snd <$> pairA p1 p2


-- d)
reverseApp :: Applicative f => f a -> f (a -> b) -> f b
reverseApp p1 f1 = f1 <*> p1



-- Question 5
{-# LANGUAGE DeriveFunctor #-}

data Validated err a
    = Success a
    | Errors [err]
    deriving (Show, Functor)

data Student = Student String Int String
    deriving Show


-- a)
instance Applicative (Validated err) where
    pure = Success

    Success f <*> Success a = Success (f a)
    Success _ <*> Errors errs = Errors errs
    Errors errs <*> Success _ = Errors errs
    Errors err1 <*> Errors err2 = Errors (err1 ++ err2)


-- b)
validateName :: String -> Validated String String
validateName name 
    | length name > 2 = Success name
    | otherwise = Errors ["Invalid name"]

validateAge :: Int -> Validated String Int
validateAge age
    | 17 < age && age < 101 = Success age
    | otherwise = Errors ["Invalid age"]

validateEmail :: String -> Validated String String
validateEmail email
    | elem '@' email = Success email
    | otherwise = Errors ["Invalid email"]


-- c)
createStudent :: String -> Int -> String -> Validated String Student
createStudent name age email = 
    Student <$> 
        validateName name <*> validateAge age <*> validateEmail email

-- d)
validateAll :: Applicative f => [f a] -> f [a]
validateAll = foldr (liftA2 (:)) (pure []) 




main :: IO ()
main = print $ createStudent "Naman" 19 "naman@imperial.ac.uk"

